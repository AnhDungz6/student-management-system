<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';

class AccountService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db   = new DbConnection();
        $this->conn = $this->db->getConnection();
    }

    public function getAllUsers()
    {
        if ($this->conn === null) {
            return [];
        }
        $stmt = $this->conn->query("SELECT id, fullname, email, role, created_at FROM users ORDER BY FIELD(role, 'admin', 'teacher', 'student'), id ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function createUser($fullname, $email, $plainPassword, $role)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối CSDL.');
        }
        $allowedRoles = ['admin', 'teacher', 'student'];
        if (!in_array($role, $allowedRoles, true)) {
            throw new InvalidArgumentException('Vai trò không hợp lệ.');
        }
        $hash = password_hash($plainPassword, PASSWORD_BCRYPT);
        $stmt = $this->conn->prepare(
            "INSERT INTO users (fullname, email, password, role) VALUES (:name, :email, :pass, :role)"
        );
        $stmt->execute([
            ':name'  => trim($fullname),
            ':email' => strtolower(trim($email)),
            ':pass'  => $hash,
            ':role'  => $role,
        ]);
    }

    // Xoa tai khoan (duoc bao ve boi Trigger trg_users_before_delete: khong cho xoa admin cuoi cung)
    public function deleteUser($id)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối CSDL.');
        }
        $stmt = $this->conn->prepare("DELETE FROM users WHERE id = :id");
        $stmt->execute([':id' => (int)$id]);
    }
}
