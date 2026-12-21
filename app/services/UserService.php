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

    // Doi mat khau ca nhan (xac minh mat khau cu, sau do goi SP sp_change_user_password qua dung DB user cua role)
    public function changePassword($userId, $email, $currentPassword, $newPassword)
    {
        if (strlen($newPassword) < 6) {
            return ['success' => false, 'message' => 'Mật khẩu mới phải có ít nhất 6 ký tự!'];
        }

        $user = $this->findByEmail($email);
        if (!$user || !password_verify($currentPassword, $user->getPassword())) {
            return ['success' => false, 'message' => 'Mật khẩu hiện tại không chính xác!'];
        }

        $roleDb   = new DbConnection();
        $roleConn = $roleDb->getConnection();
        if ($roleConn === null) {
            return ['success' => false, 'message' => 'Không thể kết nối cơ sở dữ liệu theo vai trò hiện tại!'];
        }

        try {
            $newHash = password_hash($newPassword, PASSWORD_BCRYPT);
            $stmt    = $roleConn->prepare("CALL sp_change_user_password(:uid, :hash, :by)");
            $stmt->execute([
                ':uid'  => (int)$userId,
                ':hash' => $newHash,
                ':by'   => $email,
            ]);
            $stmt->closeCursor();
            return ['success' => true, 'message' => 'Đổi mật khẩu thành công (đã ghi Audit Log)!'];
        } catch (PDOException $e) {
            return ['success' => false, 'message' => 'Lỗi đổi mật khẩu: ' . ($e->errorInfo[2] ?? $e->getMessage())];
        }
    }
}
