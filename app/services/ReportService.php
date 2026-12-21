<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';

class ReportService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db = new DbConnection();
        $this->conn = $this->db->getConnection();
    }

    public function getActiveDbUser()
    {
        return $this->db->getActiveDbUser();
    }

    // [TV4 - View] Bang xep hang GPA
    public function getGpaRanking($classId = 0)
    {
        if ($this->conn === null) {
            return [];
        }
        if ($classId > 0) {
            $stmt = $this->conn->prepare("SELECT * FROM v_student_gpa_ranking WHERE class_id = :cid");
            $stmt->execute([':cid' => (int)$classId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        $stmt = $this->conn->query("SELECT * FROM v_student_gpa_ranking");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    // [TV4 - SP] Bao cao tong hop theo lop & hoc ky
    public function getClassReport($classId = 0, $semester = '2025-1')
    {
        if ($this->conn === null) {
            return [];
        }
        $stmt = $this->conn->prepare("CALL sp_get_class_report(:cid, :sem)");
        $stmt->execute([
            ':cid' => (int)$classId,
            ':sem' => trim((string)$semester),
        ]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        $stmt->closeCursor();
        return $rows;
    }

    // [TV2 - View] Thong ke mon hoc
    public function getSubjectStatistics()
    {
        if ($this->conn === null) {
            return [];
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
        $stmt = $this->conn->query("SELECT * FROM v_audit_log_report LIMIT {$limit}");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function getAllClasses()
    {
        if ($this->conn === null) {
            return [];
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

    public function getTeachingAssignments()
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
                INNER JOIN classes c ON c.id = ta.class_id
                ORDER BY ta.semester DESC, c.class_code ASC, sub.code ASC";
        $stmt = $this->conn->query($sql);
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function getStudentOverviewByUserId($userId)
    {
        if ($this->conn === null) {
            return null;
        }
        $stmt = $this->conn->prepare("SELECT * FROM v_student_overview WHERE user_id = :uid LIMIT 1");
        $stmt->execute([':uid' => (int)$userId]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /**
     * Demo kiem thu phan quyen thuc te tren tang MySQL/MariaDB
     * Cho phep chung minh tai khoan db_student / db_teacher bi HQTCSDL chan khi chay lenh trai phep
     */
    public function runRbacProbe($probeType)
    {
        if ($this->conn === null) {
            return ['allowed' => false, 'sql' => '', 'message' => 'Không thể kết nối CSDL.'];
        }

        $probes = [
            'read_users'        => "SELECT id, email, role FROM users LIMIT 1",
            'read_audit'        => "SELECT id, action FROM audit_logs LIMIT 1",
            'read_all_grades'   => "SELECT student_code, subject_code, score FROM v_grade_details LIMIT 5",
            'read_all_students' => "SELECT student_code, full_name, gpa FROM v_student_overview LIMIT 5",
            'delete_grades'     => "DELETE FROM grades WHERE id = -99999",
            'delete_student'    => "DELETE FROM students WHERE id = -99999",
        ];

        $sql = $probes[$probeType] ?? $probes['read_users'];

        try {
            $stmt = $this->conn->query($sql);
            if ($stmt) {
                $stmt->closeCursor();
            }
            return [
                'allowed' => true,
                'sql'     => $sql,
                'db_user' => $this->getActiveDbUser(),
                'message' => 'ĐƯỢC PHÉP thực thi trên tài khoản MySQL hiện tại (' . $this->getActiveDbUser() . ').',
            ];
        } catch (PDOException $e) {
            return [
                'allowed' => false,
                'sql'     => $sql,
                'db_user' => $this->getActiveDbUser(),
                'message' => 'BỊ MYSQL CHẶN ĐÚNG PHÂN QUYỀN: ' . $e->getMessage(),
            ];
        }
    }
}
