<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';
require_once APP_ROOT . '/app/models/Grade.php';

class GradeService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db   = new DbConnection();
        $this->conn = $this->db->getConnection();
    }

    // [TV3 - View] Lấy danh sách điểm chi tiết từ dbo.v_grade_details (fail-closed cho teacher)
    public function getAllGrades($className = null, $subjectId = null, $role = 'admin', $teacherId = null, $semester = null, $status = null, $keyword = null)
    {
        $grades = [];
        $rows   = $this->getGradeDetails($className, $subjectId, $role, $teacherId, $semester, $status, $keyword);
        foreach ($rows as $row) {
            $grades[] = new Grade(
                $row['id'],
                $row['student_id'],
                $row['subject_id'],
                $row['score'],
                $row['student_code'],
                $row['student_name'],
                $row['student_class'],
                $row['subject_name'],
                $row['subject_code'] ?? null,
                $row['semester'] ?? '2025-1',
                $row['status'] ?? 'open'
            );
        }
        return $grades;
    }

    public function getGradeDetails($className = null, $subjectId = null, $role = 'admin', $teacherId = null, $semester = null, $status = null, $keyword = null)
    {
        if ($this->conn == null) {
            return [];
        }
        if ($role === 'teacher' && empty($teacherId)) {
            return [];
        }

        $sql    = "SELECT DISTINCT v.* FROM dbo.v_grade_details v";
        $where  = [];
        $params = [];

        if ($role === 'teacher') {
            $sql           .= " INNER JOIN dbo.v_section_assignments ta
                                ON ta.section_id = v.section_id AND ta.subject_id = v.subject_id AND ta.semester = v.semester";
            $where[]        = "ta.teacher_id = :tid";
            $params[':tid'] = (int)$teacherId;
        }
        if (!empty($className)) {
            $where[]               = "v.section_code = :section_code";
            $params[':section_code'] = $className;
        }
        if (!empty($subjectId)) {
            $where[]               = "v.subject_id = :subject_id";
            $params[':subject_id'] = (int)$subjectId;
        }
        if (!empty($semester)) {
            $where[]             = "v.semester = :semester";
            $params[':semester'] = trim($semester);
        }
        if (!empty($status) && in_array($status, ['open', 'locked'], true)) {
            $where[]           = "v.status = :status";
            $params[':status'] = $status;
        }
        if (!empty($keyword)) {
            $like          = '%' . trim($keyword) . '%';
            $where[]       = "(v.student_code LIKE :kw1 OR v.student_name LIKE :kw2 OR v.subject_name LIKE :kw3)";
            $params[':kw1'] = $like;
            $params[':kw2'] = $like;
            $params[':kw3'] = $like;
        }
        if (!empty($where)) {
            $sql .= " WHERE " . implode(" AND ", $where);
        }
        $sql .= " ORDER BY v.semester DESC, v.id ASC";

        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function getAvailableSemesters($openOnly = false)
    {
        if (!$this->conn) return [];
        $sql = "SELECT semester_code FROM dbo.semesters"
             . ($openOnly ? " WHERE status='open'" : "")
             . " ORDER BY semester_code DESC";
        return $this->conn->query($sql)->fetchAll(PDO::FETCH_COLUMN);
    }

    public function createSemester($code, $start, $end)
    {
        if (!preg_match('/^[1-9][0-9]{3}-[123]$/D', $code)) {
            throw new InvalidArgumentException('Chọn năm bắt đầu và học kỳ 1, 2 hoặc hè.');
        }
        if ($start && $end && $start > $end) {
            throw new InvalidArgumentException('Ngày kết thúc phải từ ngày bắt đầu trở đi.');
        }
        [$year, $term] = explode('-', $code);
        $stmt = $this->conn->prepare("EXEC dbo.sp_create_semester ?,?,?,?");
        $stmt->execute([(int)$year, (int)$term, $start ?: null, $end ?: null]);
        $stmt->closeCursor();
    }

    public function getAllClasses($role = 'admin', $teacherId = null)
    {
        if ($this->conn == null) {
            return [];
        }
        if ($role === 'teacher') {
            if (empty($teacherId)) {
                return [];
            }
            $stmt = $this->conn->prepare(
                "SELECT DISTINCT c.class_code
                 FROM dbo.v_sections c
                 INNER JOIN dbo.v_section_assignments ta ON ta.section_id = c.id
                 WHERE ta.teacher_id = :tid
                 ORDER BY c.class_code ASC"
            );
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_COLUMN);
        }
        $stmt = $this->conn->query("SELECT class_code FROM dbo.v_sections ORDER BY class_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_COLUMN) : [];
    }

    public function getGradeById($id)
    {
        if ($this->conn != null) {
            $stmt = $this->conn->prepare("SELECT * FROM dbo.v_grade_details WHERE id = :id");
            $stmt->execute([':id' => (int)$id]);
            $row = $stmt->fetch(PDO::FETCH_ASSOC);

            if ($row) {
                return new Grade(
                    $row['id'],
                    $row['student_id'],
                    $row['subject_id'],
                    $row['score'],
                    $row['student_code'],
                    $row['student_name'],
                    $row['student_class'],
                    $row['subject_name'],
                    $row['subject_code'] ?? null,
                    $row['semester'] ?? '2025-1',
                    $row['status'] ?? 'open'
                );
            }
        }
        return null;
    }

    public function canTeacherAccessGrade($gradeId, $teacherId)
    {
        if ($this->conn === null || empty($teacherId)) {
            return false;
        }
        $sql = "SELECT COUNT(*)
                FROM dbo.v_grade_details v
                INNER JOIN dbo.v_section_assignments ta
                    ON ta.section_id = v.section_id AND ta.subject_id = v.subject_id AND ta.semester = v.semester
                WHERE v.id = :gid AND ta.teacher_id = :tid";
        $stmt = $this->conn->prepare($sql);
        $stmt->execute([':gid' => (int)$gradeId, ':tid' => (int)$teacherId]);
        return ((int)$stmt->fetchColumn()) > 0;
    }

    public function getStudentByCode($studentCode)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu để kiểm tra mã sinh viên.');
        }

        $stmt = $this->conn->prepare("SELECT s.id, s.student_code, s.full_name AS student_name,
                   COALESCE(c.class_code, N'') AS student_class, s.class_id
            FROM dbo.v_visible_students s
            LEFT JOIN dbo.classes c ON c.id = s.class_id
            WHERE s.student_code = :student_code");
        $stmt->execute([':student_code' => strtoupper(trim($studentCode))]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    public function getSubjectByCode($subjectCode)
    {
        if ($this->conn === null) {
            return null;
        }

        $stmt = $this->conn->prepare("SELECT * FROM dbo.subjects WHERE UPPER(code) = :code");
        $stmt->execute([':code' => strtoupper(trim($subjectCode))]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    public function hasGradeForSubject($studentId, $subjectId, $semester = '2025-1', $excludeId = null)
    {
        if ($this->conn === null) {
            return false;
        }

        $sql    = "SELECT COUNT(*) FROM dbo.v_visible_grades WHERE student_id = :student_id AND subject_id = :subject_id AND semester = :semester";
        $params = [
            ':student_id' => (int)$studentId,
            ':subject_id' => (int)$subjectId,
            ':semester'   => trim($semester) ?: '2025-1',
        ];
        if (!empty($excludeId)) {
            $sql .= " AND id <> :exclude_id";
            $params[':exclude_id'] = (int)$excludeId;
        }

        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return ((int)$stmt->fetchColumn()) > 0;
    }

    // [TV3 - SP] Thêm / Cập nhật điểm qua sp_upsert_grade (bắt buộc cho teacher)
    public function upsertGrade($studentId, $subjectId, $semester, $score, $actorRole, $teacherId = null, $sectionId = null)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("EXEC dbo.sp_upsert_grade :sid, :subid, :sem, :score, :role, :tid, :section");
        $stmt->execute([
            ':section' => $sectionId,
            ':sid'   => (int)$studentId,
            ':subid' => (int)$subjectId,
            ':sem'   => trim((string)$semester),
            ':score' => (float)$score,
            ':role'  => $actorRole,
            ':tid'   => $teacherId ? (int)$teacherId : null,
        ]);
        $stmt->closeCursor();
    }

    public function addGrade(Grade $grade, $sectionId)
    {
        $this->upsertGrade(
            $grade->getStudentId(),
            $grade->getSubjectId(),
            $grade->getSemester(),
            $grade->getScore(),
            $_SESSION['user_role'] ?? 'admin',
            $_SESSION['teacher_id'] ?? null, $sectionId
        );
    }

    public function updateGrade(Grade $grade)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $role = $_SESSION['user_role'] ?? 'admin';
        if ($role === 'teacher') {
            $this->upsertGrade(
                $grade->getStudentId(),
                $grade->getSubjectId(),
                $grade->getSemester(),
                $grade->getScore(),
                'teacher',
                $_SESSION['teacher_id'] ?? null
            );
            return;
        }
        $stmt = $this->conn->prepare("UPDATE dbo.grades SET score = :score WHERE id = :id");
        $stmt->execute([':score' => (float)$grade->getScore(), ':id' => (int)$grade->getId()]);
    }

    public function deleteGrade($id)
    {
        if ($this->conn != null) {
            $stmt = $this->conn->prepare("DELETE FROM dbo.grades WHERE id = :id");
            $stmt->execute([':id' => (int)$id]);
        }
    }

    // [TV3 - Transaction] Nhập điểm hàng loạt qua sp_tx_batch_import_grades
    public function batchImportGrades($subjectId, $semester, $payload, $changedBy, $actorRole = 'admin', $teacherId = null, $sectionId = null)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("EXEC dbo.sp_tx_batch_import_grades :subid, :sem, :payload, :by, :role, :tid, :section");
        $stmt->execute([
            ':subid'   => (int)$subjectId,
            ':sem'     => trim((string)$semester),
            ':payload' => trim($payload),
            ':section' => $sectionId,
            ':by'      => $changedBy,
            ':role'    => $actorRole,
            ':tid'     => $teacherId ? (int)$teacherId : null,
        ]);
        $stmt->closeCursor();
    }

    // [TV4 - Transaction] Chốt & khóa điểm học kỳ qua sp_tx_lock_semester_grades
    public function lockSemesterGrades($semester, $changedBy)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("EXEC dbo.sp_tx_lock_semester_grades :sem, :by");
        $stmt->execute([
            ':sem' => trim($semester),
            ':by'  => $changedBy,
        ]);
        $stmt->closeCursor();
    }

    // [TV5 - SP] Bảng điểm & hồ sơ cá nhân của đúng sinh viên đang đăng nhập
    public function getStudentPortalData($userId)
    {
        $result = ['transcript' => [], 'profile' => null];
        if ($this->conn === null) {
            return $result;
        }
        $stmt = $this->conn->prepare("EXEC dbo.sp_get_student_transcript :uid");
        $stmt->execute([':uid' => (int)$userId]);
        $result['transcript'] = $stmt->fetchAll(PDO::FETCH_ASSOC);
        if ($stmt->nextRowset()) {
            $profile           = $stmt->fetch(PDO::FETCH_ASSOC);
            $result['profile'] = $profile ?: null;
        }
        $stmt->closeCursor();
        return $result;
    }

    public function getStudentTranscript($userId)
    {
        return $this->getStudentPortalData($userId)['transcript'];
    }
}
