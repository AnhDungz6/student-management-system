<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';
require_once APP_ROOT . '/app/models/Subject.php';

class SubjectService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db = new DbConnection();
        $this->conn = $this->db->getConnection();
    }

    public function getAllSubjects($role = 'admin', $teacherId = null, $keyword = '')
    {
        $subjects = [];
        $kw       = trim((string)$keyword);

        if ($this->conn != null) {
            if ($role === 'teacher') {
                if (empty($teacherId)) {
                    return [];
                }
                $sql = "SELECT DISTINCT s.*
                        FROM subjects s
                        INNER JOIN teaching_assignments ta ON ta.subject_id = s.id
                        WHERE ta.teacher_id = :tid";
                $params = [':tid' => (int)$teacherId];
                if ($kw !== '') {
                    $sql .= " AND (s.code LIKE :kw1 OR s.name LIKE :kw2)";
                    $params[':kw1'] = '%' . $kw . '%';
                    $params[':kw2'] = '%' . $kw . '%';
                }
                $sql .= " ORDER BY s.id ASC";
                $stmt = $this->conn->prepare($sql);
                $stmt->execute($params);
            } else {
                if ($kw !== '') {
                    $stmt = $this->conn->prepare("SELECT * FROM subjects WHERE code LIKE :kw1 OR name LIKE :kw2 ORDER BY id ASC");
                    $stmt->execute([':kw1' => '%' . $kw . '%', ':kw2' => '%' . $kw . '%']);
                } else {
                    $stmt = $this->conn->query("SELECT * FROM subjects ORDER BY id ASC");
                }
            }
            if ($stmt) {
                while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
                    $subjects[] = new Subject($row['id'], $row['code'], $row['name'], $row['credits']);
                }
            }
        }
        return $subjects;
    }

    // [TV2 - View] Thong ke mon hoc tu v_subject_statistics
    public function getSubjectStatistics()
    {
        if ($this->conn == null) {
            return [];
        }
        $stmt = $this->conn->query("SELECT * FROM v_subject_statistics ORDER BY id ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function getSubjectById($id)
    {
        if ($this->conn != null) {
            $stmt = $this->conn->prepare("SELECT * FROM subjects WHERE id = :id");
            $stmt->execute([':id' => $id]);
            $row = $stmt->fetch(PDO::FETCH_ASSOC);
            if ($row) {
                return new Subject($row['id'], $row['code'], $row['name'], $row['credits']);
            }
        }
        return null;
    }

    public function getSubjectByCode($code)
    {
        $code = strtoupper(trim($code));
        if (empty($code) || $this->conn == null) {
            return null;
        }

        $stmt = $this->conn->prepare("SELECT * FROM subjects WHERE UPPER(code) = :code");
        $stmt->execute([':code' => $code]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        return $row ? new Subject($row['id'], $row['code'], $row['name'], $row['credits']) : null;
    }

    public function codeExists($code, $excludeId = null)
    {
        $code = strtoupper(trim($code));
        if (empty($code) || $this->conn == null) {
            return false;
        }

        $sql = "SELECT COUNT(*) FROM subjects WHERE UPPER(code) = :code";
        $params = [':code' => $code];
        if (!empty($excludeId)) {
            $sql .= " AND id != :exclude_id";
            $params[':exclude_id'] = $excludeId;
        }

        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return ((int)$stmt->fetchColumn()) > 0;
    }

    public function addSubject(Subject $subject)
    {
        if ($this->conn != null) {
            $stmt = $this->conn->prepare("INSERT INTO subjects (code, name, credits) VALUES (:code, :name, :credits)");
            $stmt->execute([
                ':code'    => strtoupper(trim($subject->getCode())),
                ':name'    => trim($subject->getName()),
                ':credits' => (int)$subject->getCredits(),
            ]);
        }
    }

    public function updateSubject(Subject $subject)
    {
        if ($this->conn != null) {
            $stmt = $this->conn->prepare("UPDATE subjects SET code = :code, name = :name, credits = :credits WHERE id = :id");
            $stmt->execute([
                ':code'    => strtoupper(trim($subject->getCode())),
                ':name'    => trim($subject->getName()),
                ':credits' => (int)$subject->getCredits(),
                ':id'      => (int)$subject->getId(),
            ]);
        }
    }

    // [TV2 - Transaction + Trigger] Xoa mon hoc an toan qua sp_tx_delete_subject_safe
    public function deleteSubject($id, $changedBy = 'admin')
    {
        if ($this->conn == null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("CALL sp_tx_delete_subject_safe(:id, :by)");
        $stmt->execute([
            ':id' => (int)$id,
            ':by' => $changedBy,
        ]);
        $stmt->closeCursor();
    }

    // [TV2 - SP] Phan cong giang vien day mon hoc & lop
    public function assignTeacherSubject($teacherId, $subjectId, $classId, $semester = '2025-1')
    {
        if ($this->conn == null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("CALL sp_assign_teacher_subject(:tid, :sid, :cid, :sem)");
        $stmt->execute([
            ':tid' => (int)$teacherId,
            ':sid' => (int)$subjectId,
            ':cid' => (int)$classId,
            ':sem' => trim($semester) ?: '2025-1',
        ]);
        $stmt->closeCursor();
    }
}
