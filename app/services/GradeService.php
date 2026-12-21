<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';
require_once APP_ROOT . '/app/models/Grade.php';

class GradeService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db = new DbConnection();
        $this->conn = $this->db->getConnection();
    }

    // [TV3 - View] Lay danh sach diem chi tiet tu v_grade_details (teacher chi thay lop & mon phu trach)
    public function getAllGrades($className = null, $subjectId = null, $role = 'admin', $teacherId = null)
    {
        $grades = [];
        $rows = $this->getGradeDetails($className, $subjectId, $role, $teacherId);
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
                $row['subject_code'] ?? null
            );
        }
        return $grades;
    }

    // Tra ve mang assoc day du (co letter_grade, result_label, semester, status)
    public function getGradeDetails($className = null, $subjectId = null, $role = 'admin', $teacherId = null)
    {
        if ($this->conn == null) {
            return [];
        }
        $sql = "SELECT DISTINCT v.* FROM v_grade_details v";
        $where = [];
        $params = [];

        if ($role === 'teacher' && !empty($teacherId)) {
            $sql .= " INNER JOIN teaching_assignments ta
                      ON ta.class_id = v.class_id AND ta.subject_id = v.subject_id AND ta.semester = v.semester";
            $where[] = "ta.teacher_id = :tid";
            $params[':tid'] = (int)$teacherId;
        }
        if (!empty($className)) {
            $where[] = "v.student_class = :class_name";
            $params[':class_name'] = $className;
        }
        if (!empty($subjectId)) {
            $where[] = "v.subject_id = :subject_id";
            $params[':subject_id'] = (int)$subjectId;
        }
        if (!empty($where)) {
            $sql .= " WHERE " . implode(" AND ", $where);
        }
        $sql .= " ORDER BY v.id ASC";

        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function getAllClasses($role = 'admin', $teacherId = null)
    {
        if ($this->conn == null) {
            return [];
        }
        if ($role === 'teacher' && !empty($teacherId)) {
            $stmt = $this->conn->prepare(
                "SELECT DISTINCT c.class_code
                 FROM classes c
                 INNER JOIN teaching_assignments ta ON ta.class_id = c.id
                 WHERE ta.teacher_id = :tid
                 ORDER BY c.class_code ASC"
            );
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_COLUMN);
        }
        $stmt = $this->conn->query("SELECT class_code FROM classes ORDER BY class_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_COLUMN) : [];
    }

    public function getGradeById($id)
    {
        if ($this->conn != null) {
            $stmt = $this->conn->prepare("SELECT * FROM v_grade_details WHERE id = :id");
            $stmt->execute([':id' => $id]);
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
                    $row['subject_code'] ?? null
                );
            }
        }
        return null;
    }

    public function getStudentByCode($studentCode)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu để kiểm tra mã sinh viên.');
        }

        $stmt = $this->conn->prepare("SELECT id, student_code, full_name AS student_name, COALESCE(class_name, '') AS student_class, class_id FROM students WHERE student_code = :student_code");
        $stmt->execute([':student_code' => strtoupper(trim($studentCode))]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    public function getSubjectByCode($subjectCode)
    {
        if ($this->conn === null) {
            return null;
        }

        $stmt = $this->conn->prepare("SELECT * FROM subjects WHERE UPPER(code) = :code");
        $stmt->execute([':code' => strtoupper(trim($subjectCode))]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    public function hasGradeForSubject($studentId, $subjectId, $excludeId = null)
    {
        if ($this->conn === null) {
            return false;
        }

        $sql = "SELECT COUNT(*) FROM grades WHERE student_id = :student_id AND subject_id = :subject_id";
        $params = [':student_id' => $studentId, ':subject_id' => $subjectId];
        if (!empty($excludeId)) {
            $sql .= " AND id != :exclude_id";
            $params[':exclude_id'] = $excludeId;
        }

        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return ((int)$stmt->fetchColumn()) > 0;
    }

    // [TV3 - SP] Them / Cap nhat diem qua sp_upsert_grade (kiem tra quyen GV & khoa diem)
    public function upsertGrade($studentId, $subjectId, $semester, $score, $actorRole, $teacherId = null)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("CALL sp_upsert_grade(:sid, :subid, :sem, :score, :role, :tid)");
        $stmt->execute([
            ':sid'   => (int)$studentId,
            ':subid' => (int)$subjectId,
            ':sem'   => $semester ?: '2025-1',
            ':score' => (float)$score,
            ':role'  => $actorRole,
            ':tid'   => $teacherId ? (int)$teacherId : null,
        ]);
        $stmt->closeCursor();
    }

    public function addGrade(Grade $grade)
    {
        $this->upsertGrade(
            $grade->getStudentId(),
            $grade->getSubjectId(),
            '2025-1',
            $grade->getScore(),
            $_SESSION['user_role'] ?? 'admin',
            $_SESSION['teacher_id'] ?? null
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
                '2025-1',
                $grade->getScore(),
                'teacher',
                $_SESSION['teacher_id'] ?? null
            );
            return;
        }
        $sql = "UPDATE grades SET student_id = :student_id, subject_id = :subject_id, score = :score WHERE id = :id";
        $stmt = $this->conn->prepare($sql);
        $stmt->execute([
            ':student_id' => $grade->getStudentId(),
            ':subject_id' => $grade->getSubjectId(),
            ':score'      => $grade->getScore(),
            ':id'         => $grade->getId(),
        ]);
    }

    public function deleteGrade($id)
    {
        if ($this->conn != null) {
            $stmt = $this->conn->prepare("DELETE FROM grades WHERE id = :id");
            $stmt->execute([':id' => $id]);
        }
    }

    // [TV3 - Transaction] Nhap diem hang loat qua sp_tx_batch_import_grades (kiem tra phan cong GV theo hoc ky)
    public function batchImportGrades($subjectId, $semester, $payload, $changedBy, $actorRole = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("CALL sp_tx_batch_import_grades(:subid, :sem, :payload, :by, :role, :tid)");
        $stmt->execute([
            ':subid'   => (int)$subjectId,
            ':sem'     => $semester ?: '2025-1',
            ':payload' => trim($payload),
            ':by'      => $changedBy,
            ':role'    => $actorRole,
            ':tid'     => $teacherId ? (int)$teacherId : null,
        ]);
        $stmt->closeCursor();
    }

    // [TV4 - Transaction] Chot & khoa diem hoc ky qua sp_tx_lock_semester_grades
    public function lockSemesterGrades($semester, $changedBy)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("CALL sp_tx_lock_semester_grades(:sem, :by)");
        $stmt->execute([
            ':sem' => trim($semester),
            ':by'  => $changedBy,
        ]);
        $stmt->closeCursor();
    }

    // [TV5 - SP] Bang diem & ho so ca nhan cua dung sinh vien dang dang nhap (Row-level security)
    public function getStudentPortalData($userId)
    {
        $result = ['transcript' => [], 'profile' => null];
        if ($this->conn === null) {
            return $result;
        }
        $stmt = $this->conn->prepare("CALL sp_get_student_transcript(:uid)");
        $stmt->execute([':uid' => (int)$userId]);
        $result['transcript'] = $stmt->fetchAll(PDO::FETCH_ASSOC);
        if ($stmt->nextRowset()) {
            $profile = $stmt->fetch(PDO::FETCH_ASSOC);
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
