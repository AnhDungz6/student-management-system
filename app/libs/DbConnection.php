<?php
class DbConnection
{
    private $host;
    private $user;
    private $pass;
    private $dbname;
    private $conn;
    private $activeDbUser;
    private $lastError;

    /**
     * Ket noi CSDL nghiem ngat theo dung tai khoan MySQL cua tung vai tro (RBAC)
     * Khong tu dong quay ve root de dam bao tinh bao mat cua HQTCSDL.
     *
     * @param string|null $role 'admin' | 'teacher' | 'student' | 'auth' | null (auto from session)
     */
    public function __construct($role = null)
    {
        $this->host   = DB_HOST;
        $this->dbname = DB_NAME;

        if ($role === null) {
            $role = $_SESSION['user_role'] ?? '';
        }

        // Khi xac thuc dang nhap ('auth'), chi dung tai khoan db_admin de doc bang users
        $lookupRole   = ($role === 'auth') ? 'admin' : $role;
        $roleAccounts = defined('DB_ROLE_ACCOUNTS') ? DB_ROLE_ACCOUNTS : [];

        if (!isset($roleAccounts[$lookupRole])) {
            $this->conn         = null;
            $this->activeDbUser = null;
            $this->lastError    = 'Vai trò không hợp lệ hoặc chưa được cấu hình tài khoản CSDL.';
            return;
        }

        $this->user = $roleAccounts[$lookupRole]['user'];
        $this->pass = $roleAccounts[$lookupRole]['pass'];

        $this->connect();
    }

    private function connect()
    {
        $dsn = "mysql:host={$this->host};dbname={$this->dbname};charset=utf8mb4";
        $options = [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ];

        try {
            $this->conn         = new PDO($dsn, $this->user, $this->pass, $options);
            $this->activeDbUser = $this->user;
            $this->lastError    = null;
        } catch (PDOException $e) {
            // Khong fallback ve root! Tu choi ket noi de giu vung phan quyen RBAC.
            $this->conn         = null;
            $this->activeDbUser = null;
            $this->lastError    = $e->getMessage();
            return;
        }

        // Gan bien phien @app_current_user de Trigger audit_logs ghi nhan dung email nguoi dung
        if ($this->conn !== null && !empty($_SESSION['user_email'])) {
            try {
                $stmt = $this->conn->prepare("SET @app_current_user = :email");
                $stmt->execute([':email' => $_SESSION['user_email']]);
            } catch (PDOException $e) {
                // Bo qua neu phien khong can bien nay
            }
        }
    }

    public function getConnection()
    {
        return $this->conn;
    }

    public function getActiveDbUser()
    {
        return $this->activeDbUser ?? 'N/A';
    }

    public function getLastError()
    {
        return $this->lastError;
    }
}
