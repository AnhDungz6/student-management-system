<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';

class ClassService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db   = new DbConnection();
        $this->conn = $this->db->getConnection();
    }

    public function getClasses($role = 'admin', $teacherId = null)
    {
        if ($this->conn === null) {
            return [];
        }

        if ($role === 'teacher') {
            if (empty($teacherId)) {
                return [];
            }
            $sql = "SELECT DISTINCT c.*, t.full_name AS advisor_name
                    FROM dbo.classes c
                    INNER JOIN dbo.teaching_assignments ta ON ta.class_id = c.id
                    LEFT JOIN dbo.teachers t ON t.id = c.advisor_id
                    WHERE ta.teacher_id = :tid
                    ORDER BY c.class_code ASC";
            $stmt = $this->conn->prepare($sql);
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }

        $sql = "SELECT c.*, t.full_name AS advisor_name
                FROM dbo.classes c
                LEFT JOIN dbo.teachers t ON t.id = c.advisor_id
                ORDER BY c.class_code ASC";
        $stmt = $this->conn->query($sql);
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function getAllTeachers()
    {
        if ($this->conn === null) {
            return [];
        }
        $stmt = $this->conn->query("SELECT id, teacher_code, full_name FROM dbo.teachers ORDER BY teacher_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function addClass($code, $name, $maxStudents, $advisorId = null)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối CSDL SQL Server.');
        }
        $stmt = $this->conn->prepare(
            "INSERT INTO dbo.classes (class_code, class_name, max_students, current_students, advisor_id)
             VALUES (:code, :name, :max, 0, :adv)"
        );
        $stmt->execute([
            ':code' => strtoupper(trim($code)),
            ':name' => trim($name),
            ':max'  => max(1, (int)$maxStudents),
            ':adv'  => $advisorId ? (int)$advisorId : null,
        ]);
    }

    public function deleteClass($id)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối CSDL SQL Server.');
        }
        $stmt = $this->conn->prepare("DELETE FROM dbo.classes WHERE id = :id");
        $stmt->execute([':id' => (int)$id]);
    }
}
