<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';
require_once APP_ROOT . '/app/models/User.php';

class UserService
{
    private $conn;

    public function __construct()
    {
        // Sử dụng tài khoản login_auth tối thiểu chỉ phục vụ xác thực đăng nhập
        $db         = new DbConnection('auth');
        $this->conn = $db->getConnection();
    }

    public function findByEmail($email)
    {
        if ($this->conn == null || empty($email)) {
            return null;
        }

        $email = strtolower(trim($email));
        $stmt  = $this->conn->prepare("SELECT TOP 1 * FROM dbo.users WHERE LOWER(email) = :email");
        $stmt->execute([':email' => $email]);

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
        $stmt = $this->conn->prepare("SELECT TOP 1 id FROM dbo.teachers WHERE user_id = :uid");
        $stmt->execute([':uid' => (int)$userId]);
        $val = $stmt->fetchColumn();
        return $val ? (int)$val : null;
    }

    public function getStudentIdByUserId($userId)
    {
        if ($this->conn == null) {
            return null;
        }
        $stmt = $this->conn->prepare("SELECT TOP 1 id FROM dbo.students WHERE user_id = :uid");
        $stmt->execute([':uid' => (int)$userId]);
        $val = $stmt->fetchColumn();
        return $val ? (int)$val : null;
    }

    public function login($identifier, $password)
    {
        if ($this->conn == null) {
            return ['success' => false, 'message' => 'Không thể kết nối cơ sở dữ liệu SQL Server! Vui lòng kiểm tra dịch vụ SQL Server.'];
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

        $token = bin2hex(random_bytes(32));
        try {
            $stmt = $this->conn->prepare('EXEC dbo.sp_open_session :uid, :token');
            $stmt->execute([':uid' => $user->getId(), ':token' => $token]);
            $stmt->closeCursor();
        } catch (PDOException $e) {
            return ['success' => false, 'message' => 'Không tạo được phiên đăng nhập. Hãy kiểm tra kết nối và phiên bản CSDL.'];
        }

        return [
            'db_token'   => $token,
            'success'    => true,
            'message'    => 'Đăng nhập thành công!',
            'user'       => $user,
            'teacher_id' => $teacherId,
            'student_id' => $studentId,
        ];
    }

    public function closeSession($token)
    {
        if ($this->conn && $token) {
            $stmt = $this->conn->prepare('EXEC dbo.sp_close_session :token');
            $stmt->execute([':token' => $token]);
            $stmt->closeCursor();
        }
    }

    // Đổi mật khẩu cá nhân thông qua Stored Procedure sp_change_user_password theo đúng login vai trò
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
            return ['success' => false, 'message' => 'Không thể kết nối SQL Server theo vai trò hiện tại!'];
        }

        try {
            $newHash = password_hash($newPassword, PASSWORD_BCRYPT);
            $stmt    = $roleConn->prepare("EXEC dbo.sp_change_user_password :uid, :hash, :by");
            $stmt->execute([
                ':uid'  => (int)$userId,
                ':hash' => $newHash,
                ':by'   => $email,
            ]);
            $stmt->closeCursor();
            return ['success' => true, 'message' => 'Đổi mật khẩu thành công!'];
        } catch (PDOException $e) {
            return ['success' => false, 'message' => 'Lỗi đổi mật khẩu: ' . DbConnection::cleanSqlMessage($e)];
        }
    }
}
