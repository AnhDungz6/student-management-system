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

    public function getAllUsers($keyword = '', $roleFilter = '')
    {
        if ($this->conn === null) {
            return [];
        }
        $sql = "SELECT u.id, u.fullname, u.email, u.role, u.created_at,
                       t.teacher_code, s.student_code
                FROM dbo.users u
                LEFT JOIN dbo.teachers t ON t.user_id = u.id
                LEFT JOIN dbo.students s ON s.user_id = u.id";
        $where  = [];
        $params = [];

        if (trim($roleFilter) !== '' && in_array($roleFilter, ['admin', 'teacher', 'student'], true)) {
            $where[]         = "u.role = :role";
            $params[':role'] = $roleFilter;
        }
        if (trim($keyword) !== '') {
            $like          = '%' . trim($keyword) . '%';
            $where[]       = "(u.fullname LIKE :kw1 OR u.email LIKE :kw2 OR t.teacher_code LIKE :kw3 OR s.student_code LIKE :kw4)";
            $params[':kw1'] = $like;
            $params[':kw2'] = $like;
            $params[':kw3'] = $like;
            $params[':kw4'] = $like;
        }
        if (!empty($where)) {
            $sql .= " WHERE " . implode(" AND ", $where);
        }
        $sql .= " ORDER BY CASE u.role WHEN 'admin' THEN 1 WHEN 'teacher' THEN 2 ELSE 3 END, u.id ASC";

        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function getAllClasses()
    {
        if ($this->conn === null) {
            return [];
        }
        $stmt = $this->conn->query("SELECT id, class_code, class_name, current_students, max_students FROM dbo.classes ORDER BY class_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function createUser($fullname, $email, $plainPassword, $role, $extra = [], $changedBy = 'admin')
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối CSDL SQL Server.');
        }

        $allowedRoles = ['admin', 'teacher', 'student'];
        if (!in_array($role, $allowedRoles, true)) {
            throw new InvalidArgumentException('Vai trò không hợp lệ.');
        }

        $fullname = trim($fullname);
        $email    = strtolower(trim($email));
        $hash     = password_hash($plainPassword, PASSWORD_BCRYPT);

        if ($role === 'student') {
            $studentCode = strtoupper(trim($extra['student_code'] ?? ''));
            $classId     = (int)($extra['class_id'] ?? 0);
            if ($studentCode === '') {
                $studentCode = 'SV' . str_pad((string)random_int(100, 9999), 4, '0', STR_PAD_LEFT);
            }
            $stmt = $this->conn->prepare("EXEC dbo.sp_tx_register_student_with_account :code, :name, :email, :pass, :phone, :cid, :dob, :gender, :by");
            $stmt->execute([
                ':code'   => $studentCode,
                ':name'   => $fullname,
                ':email'  => $email,
                ':pass'   => $hash,
                ':phone'  => !empty($extra['phone']) ? trim($extra['phone']) : null,
                ':cid'    => $classId > 0 ? $classId : null,
                ':dob'    => !empty($extra['date_of_birth']) ? $extra['date_of_birth'] : null,
                ':gender' => !empty($extra['gender']) ? $extra['gender'] : 'Nam',
                ':by'     => $changedBy,
            ]);
            $stmt->closeCursor();
            return;
        }

        if ($role === 'teacher') {
            $department  = trim($extra['department'] ?? '') ?: 'Công nghệ thông tin';
            $teacherCode = strtoupper(trim($extra['teacher_code'] ?? ''));

            try {
                $this->conn->beginTransaction();

                $stmt = $this->conn->prepare("INSERT INTO dbo.users (fullname, email, password, role) OUTPUT INSERTED.id VALUES (:name, :email, :pass, 'teacher')");
                $stmt->execute([':name' => $fullname, ':email' => $email, ':pass' => $hash]);
                $userId = (int)$stmt->fetchColumn();
                $stmt->closeCursor();

                if ($teacherCode === '') {
                    $teacherCode = 'GV' . str_pad((string)$userId, 3, '0', STR_PAD_LEFT);
                }

                $stmtT = $this->conn->prepare(
                    "INSERT INTO dbo.teachers (user_id, teacher_code, full_name, email, department)
                     VALUES (:uid, :code, :name, :email, :dept)"
                );
                $stmtT->execute([
                    ':uid'   => $userId,
                    ':code'  => $teacherCode,
                    ':name'  => $fullname,
                    ':email' => $email,
                    ':dept'  => $department,
                ]);

                $stmtLog = $this->conn->prepare(
                    "INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
                     SELECT 'teachers', 'CREATE_TEACHER_ACCOUNT', :rid, NULL, :val, user_id, email
                     FROM dbo.fn_session_user() WHERE role='admin';
                     IF @@ROWCOUNT<>1 THROW 50052, N'Cần phiên giáo vụ hợp lệ.', 1;"
                );
                $stmtLog->execute([
                    ':rid' => $userId,
                    ':val' => "teacher_code={$teacherCode}, email={$email}",
                ]);

                $this->conn->commit();
            } catch (PDOException $e) {
                if ($this->conn->inTransaction()) {
                    $this->conn->rollBack();
                }
                throw $e;
            }
            return;
        }

        $stmt = $this->conn->prepare("INSERT INTO dbo.users (fullname, email, password, role) VALUES (:name, :email, :pass, 'admin')");
        $stmt->execute([
            ':name'  => $fullname,
            ':email' => $email,
            ':pass'  => $hash,
        ]);
    }

    public function deleteUser($id)
    {
        if ($this->conn === null) {
            throw new RuntimeException('Không thể kết nối CSDL SQL Server.');
        }
        $stmt = $this->conn->prepare("DELETE FROM dbo.users WHERE id = :id");
        $stmt->execute([':id' => (int)$id]);
    }
}
