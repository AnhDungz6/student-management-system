<?php
class DbConnection
{
    private $host;
    private $user;
    private $pass;
    private $dbname;
    private $conn;
    private $activeDbUser;

    /**
     * @param string|null $role 'admin' | 'teacher' | 'student' | 'auth' | null (auto from session)
     */
    public function __construct($role = null)
    {
        $this->host = DB_HOST;
        $this->dbname = DB_NAME;

        if ($role === null) {
            $role = $_SESSION['user_role'] ?? 'admin';
        }

        // Khi xac thuc dang nhap ('auth'), dung db_admin (hoac fallback root) de doc bang users
        $lookupRole = ($role === 'auth') ? 'admin' : $role;
        $roleAccounts = defined('DB_ROLE_ACCOUNTS') ? DB_ROLE_ACCOUNTS : [];

        if (isset($roleAccounts[$lookupRole])) {
            $this->user = $roleAccounts[$lookupRole]['user'];
            $this->pass = $roleAccounts[$lookupRole]['pass'];
        } else {
            $this->user = DB_USER;
            $this->pass = DB_PASS;
        }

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
            $this->conn = new PDO($dsn, $this->user, $this->pass, $options);
            $this->activeDbUser = $this->user;
        } catch (PDOException $e) {
            // Fallback ve tai khoan mac dinh (root) neu chua chay phan GRANT ROLE
            if ($this->user !== DB_USER) {
                try {
                    $this->conn = new PDO($dsn, DB_USER, DB_PASS, $options);
                    $this->activeDbUser = DB_USER . ' (fallback)';
                } catch (PDOException $e2) {
                    $this->conn = null;
                    $this->activeDbUser = null;
                    return;
                }
            } else {
                $this->conn = null;
                $this->activeDbUser = null;
                return;
            }
        }

        // Gan bien phien @app_current_user de Trigger audit_logs ghi nhan dung email nguoi dung
        if ($this->conn !== null && !empty($_SESSION['user_email'])) {
            try {
                $stmt = $this->conn->prepare("SET @app_current_user = :email");
                $stmt->execute([':email' => $_SESSION['user_email']]);
            } catch (PDOException $e) {
                // Bo qua neu khong set duoc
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
}
