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
     * Kết nối Microsoft SQL Server 2022 qua PDO_SQLSRV theo đúng Login của từng vai trò.
     * Tuyệt đối KHÔNG dùng sa và KHÔNG tự động chuyển về tài khoản quản trị khi lỗi.
     *
     * @param string|null $role 'admin' | 'teacher' | 'student' | 'auth' | null (tự động lấy từ session)
     */
    public function __construct($role = null)
    {
        $this->host   = DB_HOST;
        $this->dbname = DB_NAME;

        if ($role === null) {
            $role = $_SESSION['user_role'] ?? '';
        }

        $roleAccounts = defined('DB_ROLE_ACCOUNTS') ? DB_ROLE_ACCOUNTS : [];

        if (!isset($roleAccounts[$role])) {
            $this->conn         = null;
            $this->activeDbUser = null;
            $this->lastError    = 'Vai trò không hợp lệ hoặc chưa được cấu hình tài khoản SQL Server.';
            return;
        }

        $this->user = $roleAccounts[$role]['user'];
        $this->pass = $roleAccounts[$role]['pass'];

        $this->connect();
    }

    private function connect()
    {
        $dsn = "sqlsrv:Server={$this->host};Database={$this->dbname};TrustServerCertificate=1";
        $options = [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ];

        try {
            $this->conn         = new PDO($dsn, $this->user, $this->pass, $options);
            $this->activeDbUser = $this->user;
            $this->lastError    = null;
        } catch (PDOException $e) {
            $this->conn         = null;
            $this->activeDbUser = null;
            $this->lastError    = $e->getMessage();
            return;
        }

        if ($this->user !== DB_ROLE_ACCOUNTS['auth']['user']) {
            try {
                $stmt = $this->conn->prepare(
                    "DECLARE @token VARCHAR(64) = :token;
                     EXEC sys.sp_set_session_context @key=N'app_token', @value=@token;
                     SELECT user_id FROM dbo.fn_session_user()"
                );
                $stmt->execute([':token' => $_SESSION['db_token'] ?? '']);
                $uid = $stmt->fetchColumn();
                $stmt->closeCursor();
                if (!$uid || (int)$uid !== (int)($_SESSION['user_id'] ?? 0)) {
                    $this->conn = null;
                    $this->lastError = 'Phiên đăng nhập đã hết hạn.';
                    $_SESSION['db_expires'] = 0;
                }
            } catch (PDOException $e) {
                $this->conn = null;
                $this->lastError = $e->getMessage();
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

    /**
     * Làm sạch thông báo lỗi từ ODBC Driver / SQL Server THROW để hiển thị đẹp cho người dùng
     */
    public static function cleanSqlMessage(PDOException $e)
    {
        $raw = $e->errorInfo[2] ?? $e->getMessage();
        return trim(preg_replace('/^(\[[^\]]+\])+/', '', (string)$raw));
    }
}
