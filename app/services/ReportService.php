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

    public function getActiveDbUser()
    {
        return $this->db->getActiveDbUser();
    }

    // [TV4 - View] Bang xep hang GPA (fail-closed cho teacher)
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
                    FROM v_student_gpa_ranking r
                    WHERE r.class_id IN (
                        SELECT DISTINCT ta.class_id FROM teaching_assignments ta WHERE ta.teacher_id = :tid
                    )";
            $params = [':tid' => (int)$teacherId];
            if ($classId > 0) {
                $sql .= " AND r.class_id = :cid";
                $params[':cid'] = (int)$classId;
            }
            $stmt = $this->conn->prepare($sql);
            $stmt->execute($params);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        if ($classId > 0) {
            $stmt = $this->conn->prepare("SELECT * FROM v_student_gpa_ranking WHERE class_id = :cid");
            $stmt->execute([':cid' => (int)$classId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        $stmt = $this->conn->query("SELECT * FROM v_student_gpa_ranking");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    // [TV4 - SP] Bao cao tong hop theo lop & hoc ky (fail-closed cho teacher)
    public function getClassReport($classId = 0, $semester = '2025-1', $role = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            return [];
        }
        if ($role === 'teacher' && empty($teacherId)) {
            return [];
        }

        $stmt = $this->conn->prepare("CALL sp_get_class_report(:cid, :sem)");
        $stmt->execute([
            ':cid' => (int)$classId,
            ':sem' => trim((string)$semester),
        ]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        $stmt->closeCursor();

        if ($role === 'teacher') {
            $allowedIds = array_column($this->getAllClasses('teacher', $teacherId), 'id');
            $rows = array_values(array_filter($rows, fn($r) => in_array($r['class_id'], $allowedIds)));
        }
        return $rows;
    }

    // [TV2 - View] Thong ke mon hoc (teacher chi thay cac mon duoc phan cong, fail-closed)
    public function getSubjectStatistics($role = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            return [];
        }
        if ($role === 'teacher') {
            if (empty($teacherId)) {
                return [];
            }
            $stmt = $this->conn->prepare(
                "SELECT v.*
                 FROM v_subject_statistics v
                 WHERE v.id IN (
                     SELECT DISTINCT ta.subject_id
                     FROM teaching_assignments ta
                     WHERE ta.teacher_id = :tid
                 )
                 ORDER BY v.id ASC"
            );
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        $stmt = $this->conn->query("SELECT * FROM v_subject_statistics ORDER BY id ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    // [TV5 - View] Nhat ky he thong (chi admin duoc xem)
    public function getAuditLogs($limit = 30)
    {
        if ($this->conn === null) {
            return [];
        }
        $limit = max(1, min(100, (int)$limit));
        $stmt  = $this->conn->query("SELECT * FROM v_audit_log_report LIMIT {$limit}");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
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
                 FROM classes c
                 INNER JOIN teaching_assignments ta ON ta.class_id = c.id
                 WHERE ta.teacher_id = :tid
                 ORDER BY c.class_code ASC"
            );
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        $stmt = $this->conn->query("SELECT * FROM classes ORDER BY class_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function getAllTeachers()
    {
        if ($this->conn === null) {
            return [];
        }
        $stmt = $this->conn->query("SELECT * FROM teachers ORDER BY teacher_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function getTeachingAssignments($role = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            return [];
        }
        $sql = "SELECT ta.id, ta.semester, t.teacher_code, t.full_name AS teacher_name,
                       sub.code AS subject_code, sub.name AS subject_name,
                       c.class_code, c.class_name
                FROM teaching_assignments ta
                INNER JOIN teachers t ON t.id = ta.teacher_id
                INNER JOIN subjects sub ON sub.id = ta.subject_id
                INNER JOIN classes c ON c.id = ta.class_id";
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
}
