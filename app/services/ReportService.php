<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';

class ReportService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db   = new DbConnection();
        $this->conn = $this->db->getConnection();
    }

    // [TV4 - View] Bảng xếp hạng GPA (ORDER BY tường minh giảm dần theo GPA)
    public function getGpaRanking($classId = 0, $role = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            return [];
        }
        if ($role === 'teacher') {
            if (empty($teacherId)) {
                return [];
            }
            $sql = "SELECT r.*
                    FROM dbo.v_student_gpa_ranking r
                    WHERE r.class_id IN (
                        SELECT DISTINCT ta.class_id FROM dbo.teaching_assignments ta WHERE ta.teacher_id = :tid
                    )";
            $params = [':tid' => (int)$teacherId];
            if ($classId > 0) {
                $sql .= " AND r.class_id = :cid";
                $params[':cid'] = (int)$classId;
            }
            $sql .= " ORDER BY r.gpa DESC, r.earned_credits DESC, r.student_code ASC";
            $stmt = $this->conn->prepare($sql);
            $stmt->execute($params);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }

        if ($classId > 0) {
            $stmt = $this->conn->prepare(
                "SELECT * FROM dbo.v_student_gpa_ranking WHERE class_id = :cid ORDER BY gpa DESC, earned_credits DESC, student_code ASC"
            );
            $stmt->execute([':cid' => (int)$classId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }

        $stmt = $this->conn->query("SELECT * FROM dbo.v_student_gpa_ranking ORDER BY gpa DESC, earned_credits DESC, student_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    // [TV4 - SP] Báo cáo tổng hợp theo lớp & học kỳ (teacher chỉ thống kê điểm trong môn phụ trách)
    public function getClassReport($classId = 0, $semester = '2025-1', $role = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            return [];
        }
        $semester = trim((string)$semester);

        if ($role === 'teacher') {
            if (empty($teacherId)) {
                return [];
            }
            $sql = "SELECT
                        c.id AS class_id,
                        c.class_code,
                        c.class_name,
                        c.current_students,
                        c.max_students,
                        COUNT(DISTINCT g.id) AS total_grade_entries,
                        CAST(ISNULL(ROUND(AVG(g.score), 2), 0.00) AS DECIMAL(4,2)) AS avg_score,
                        ISNULL(SUM(CASE WHEN g.score >= 8.00 THEN 1 ELSE 0 END), 0) AS excellent_count,
                        ISNULL(SUM(CASE WHEN g.score >= 4.00 THEN 1 ELSE 0 END), 0) AS passed_count,
                        ISNULL(SUM(CASE WHEN g.score < 4.00 THEN 1 ELSE 0 END), 0)  AS failed_count
                    FROM dbo.classes c
                    INNER JOIN (
                        SELECT DISTINCT class_id
                        FROM dbo.teaching_assignments
                        WHERE teacher_id = :tid1
                          AND (:sem1 = '' OR semester = :sem2)
                    ) tc ON tc.class_id = c.id
                    LEFT JOIN dbo.v_visible_students s ON s.class_id = c.id
                    LEFT JOIN dbo.v_visible_grades g ON g.student_id = s.id
                        AND (:sem3 = '' OR g.semester = :sem4)
                        AND EXISTS (
                            SELECT 1 FROM dbo.teaching_assignments ta2
                            WHERE ta2.teacher_id = :tid2
                              AND ta2.class_id   = c.id
                              AND ta2.subject_id = g.subject_id
                              AND ta2.semester   = g.semester
                        )
                    WHERE (:cid1 = 0 OR c.id = :cid2)
                    GROUP BY c.id, c.class_code, c.class_name, c.current_students, c.max_students
                    ORDER BY c.class_code ASC";
            $stmt = $this->conn->prepare($sql);
            $stmt->execute([
                ':tid1' => (int)$teacherId,
                ':tid2' => (int)$teacherId,
                ':sem1' => $semester,
                ':sem2' => $semester,
                ':sem3' => $semester,
                ':sem4' => $semester,
                ':cid1' => (int)$classId,
                ':cid2' => (int)$classId,
            ]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }

        $stmt = $this->conn->prepare("EXEC dbo.sp_get_class_report :cid, :sem");
        $stmt->execute([
            ':cid' => (int)$classId,
            ':sem' => $semester,
        ]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        $stmt->closeCursor();
        return $rows;
    }

    // Lọc trước khi tổng hợp. Tỷ lệ đạt tính theo lượt điểm, số SV tính phân biệt.
    public function getSubjectStatistics($role = 'admin', $teacherId = null, $classId = 0, $semester = '')
    {
        if (!$this->conn || ($role === 'teacher' && !$teacherId)) return [];
        if ($role === 'admin' && !$classId && $semester === '') {
            return $this->conn->query("SELECT * FROM dbo.v_subject_statistics ORDER BY id")->fetchAll();
        }

        $where = ['1=1'];
        $params = [];
        if ($role === 'teacher') {
            $where[] = "EXISTS (SELECT 1 FROM dbo.teaching_assignments a
                        WHERE a.teacher_id=:tid AND a.class_id=g.class_id
                          AND a.semester=g.semester AND a.subject_id=g.subject_id)";
            $params[':tid'] = (int)$teacherId;
        }
        if ($classId > 0) {
            $where[] = 'g.class_id=:cid';
            $params[':cid'] = (int)$classId;
        }
        if ($semester !== '') {
            $where[] = 'g.semester=:sem';
            $params[':sem'] = $semester;
        }
        $sql = "SELECT g.subject_id AS id, g.subject_code AS code, g.subject_name AS name, g.credits,
                       COUNT(DISTINCT g.student_id) AS student_count, COUNT(*) AS grade_count,
                       CAST(AVG(g.score) AS DECIMAL(4,2)) AS avg_score,
                       MAX(g.score) AS max_score, MIN(g.score) AS min_score,
                       CAST(100.0*SUM(CASE WHEN g.score>=4 THEN 1 ELSE 0 END)/COUNT(*) AS DECIMAL(5,2)) AS pass_rate
                FROM dbo.v_grade_details g WHERE " . implode(' AND ', $where) . "
                GROUP BY g.subject_id, g.subject_code, g.subject_name, g.credits ORDER BY g.subject_id";
        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll();
    }

    // [TV5 - View] Nhật ký hệ thống (dùng TOP trong T-SQL)
    public function getAuditLogs($limit = 50, $tableFilter = '', $keyword = '')
    {
        if ($this->conn === null) {
            return [];
        }
        $limit  = max(1, min(200, (int)$limit));
        $sql    = "SELECT TOP ({$limit}) * FROM dbo.v_audit_log_report";
        $where  = [];
        $params = [];

        if (trim($tableFilter) !== '') {
            $where[]        = "table_name = :tbl";
            $params[':tbl'] = trim($tableFilter);
        }
        if (trim($keyword) !== '') {
            $like          = '%' . trim($keyword) . '%';
            $where[]       = "(action LIKE :k1 OR old_value LIKE :k2 OR new_value LIKE :k3 OR actor_name LIKE :k4 OR changed_by LIKE :k5)";
            $params[':k1'] = $like;
            $params[':k2'] = $like;
            $params[':k3'] = $like;
            $params[':k4'] = $like;
            $params[':k5'] = $like;
        }
        if (!empty($where)) {
            $sql .= " WHERE " . implode(" AND ", $where);
        }
        $sql .= " ORDER BY changed_at DESC, id DESC";

        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function getAllClasses($role = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            return [];
        }
        if ($role === 'teacher') {
            if (empty($teacherId)) {
                return [];
            }
            $stmt = $this->conn->prepare(
                "SELECT DISTINCT c.*
                 FROM dbo.classes c
                 INNER JOIN dbo.teaching_assignments ta ON ta.class_id = c.id
                 WHERE ta.teacher_id = :tid
                 ORDER BY c.class_code ASC"
            );
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        $stmt = $this->conn->query("SELECT * FROM dbo.classes ORDER BY class_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function getAllTeachers()
    {
        if ($this->conn === null) {
            return [];
        }
        $stmt = $this->conn->query("SELECT * FROM dbo.teachers ORDER BY teacher_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function getTeachingAssignments($role = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            return [];
        }
        $sql = "SELECT ta.id, ta.semester, ta.teacher_id, ta.subject_id, ta.class_id,
                       t.teacher_code, t.full_name AS teacher_name,
                       sub.code AS subject_code, sub.name AS subject_name, sub.credits,
                       c.class_code, c.class_name, c.current_students
                FROM dbo.teaching_assignments ta
                INNER JOIN dbo.teachers t   ON t.id   = ta.teacher_id
                INNER JOIN dbo.subjects sub ON sub.id = ta.subject_id
                INNER JOIN dbo.classes  c   ON c.id   = ta.class_id";
        if ($role === 'teacher') {
            if (empty($teacherId)) {
                return [];
            }
            $sql .= " WHERE ta.teacher_id = :tid ORDER BY ta.semester DESC, c.class_code ASC, sub.code ASC";
            $stmt = $this->conn->prepare($sql);
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        $sql .= " ORDER BY ta.semester DESC, c.class_code ASC, sub.code ASC";
        $stmt = $this->conn->query($sql);
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function deleteAssignment($id)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối CSDL.');
        }
        $stmt = $this->conn->prepare("DELETE FROM dbo.teaching_assignments WHERE id = :id");
        $stmt->execute([':id' => (int)$id]);
    }
}
