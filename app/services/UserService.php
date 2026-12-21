<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';
require_once APP_ROOT . '/app/models/User.php';

class UserService
{
    private $conn;

    public function __construct()
    {
        $db = new DbConnection('auth');
        $this->conn = $db->getConnection();
    }

    public function findByEmail($email)
    {
        if ($this->conn == null || empty($email)) {
            return null;
        }

        $email = trim($email);
        $stmt = $this->conn->prepare("SELECT * FROM users WHERE email = :email LIMIT 1");
        $stmt->execute([':email' => strtolower($email)]);

        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if ($row) {
            return new User(
                $row['id'],
                $row['fullname'],
                $row['email'],
                $row['password'],
                $row['role'],
                $row['created_at']
            );
        }
        return null;
    }

    public function getTeacherIdByUserId($userId)
    {
        if ($this->conn == null) {
            return null;
        }
        $stmt = $this->conn->prepare("SELECT id FROM teachers WHERE user_id = :uid LIMIT 1");
        $stmt->execute([':uid' => $userId]);
        $val = $stmt->fetchColumn();
        return $val ? (int)$val : null;
    }

    public function getStudentIdByUserId($userId)
    {
        if ($this->conn == null) {
            return null;
        }
        $stmt = $this->conn->prepare("SELECT id FROM students WHERE user_id = :uid LIMIT 1");
        $stmt->execute([':uid' => $userId]);
        $val = $stmt->fetchColumn();
        return $val ? (int)$val : null;
    }

    public function login($identifier, $password)
    {
        if ($this->conn == null) {
            return ['success' => false, 'message' => 'Không thể kết nối cơ sở dữ liệu! Vui lòng kiểm tra lại MySQL trong XAMPP.'];
        }

        $identifier = trim($identifier);
        if (empty($identifier) || empty($password)) {
            return ['success' => false, 'message' => 'Vui lòng nhập đầy đủ thông tin đăng nhập!'];
        }

        $user = $this->findByEmail($identifier);
        if (!$user || !password_verify($password, $user->getPassword())) {
            return ['success' => false, 'message' => 'Email hoặc mật khẩu không chính xác!'];
        }

        $allowedRoles = ['admin', 'teacher', 'student'];
        if (!in_array($user->getRole(), $allowedRoles, true)) {
            return ['success' => false, 'message' => 'Tài khoản không có vai trò hợp lệ trong hệ thống!'];
        }

        $teacherId = ($user->getRole() === 'teacher') ? $this->getTeacherIdByUserId($user->getId()) : null;
        $studentId = ($user->getRole() === 'student') ? $this->getStudentIdByUserId($user->getId()) : null;

        return [
            'success'    => true,
            'message'    => 'Đăng nhập thành công!',
            'user'       => $user,
            'teacher_id' => $teacherId,
            'student_id' => $studentId,
        ];
    }
}
