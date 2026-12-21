<?php

require_once APP_ROOT . '/app/libs/DbConnection.php';
require_once APP_ROOT . '/app/models/Student.php';

class StudentService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db = new DbConnection();
        $this->conn = $this->db->getConnection();
    }

    private function nullIfEmpty($value)
    {
        $value = trim((string)$value);
        return $value === '' ? null : $value;
    }

    private function rowToStudent($row)
    {
        return new Student(
            $row['id'],
            $row['student_code'],
            $row['full_name'],
            $row['email'],
            $row['phone'],
            $row['class_code'] ?? $row['class_name'] ?? '',
            $row['date_of_birth'],
            $row['gender']
        );
    }

    // Lay danh sach sinh vien (su dung View v_student_overview)
    public function getAllStudents()
    {
        $students = [];
        if ($this->conn != null) {
            $stmt = $this->conn->query("SELECT * FROM v_student_overview ORDER BY id ASC");
            if ($stmt) {
                while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
                    $students[] = $this->rowToStudent($row);
                }
            }
        }
        return $students;
    }

    // [TV1 - SP] Tim kiem & loc sinh vien (phan quyen du lieu: teacher chi thay lop phu trach)
    public function searchStudents($keyword = '', $classId = 0, $role = 'admin', $teacherId = null)
    {
        $rows = [];
        if ($this->conn != null) {
            if ($role === 'teacher') {
                if (empty($teacherId)) {
                    return [];
                }
                $kw = trim((string)$keyword);
                $sql = "SELECT v.*
                        FROM v_student_overview v
                        WHERE v.class_id IN (
                            SELECT DISTINCT ta.class_id
                            FROM teaching_assignments ta
                            WHERE ta.teacher_id = :tid
                        )";
                $params = [':tid' => (int)$teacherId];
                if ((int)$classId > 0) {
                    $sql .= " AND v.class_id = :cid";
                    $params[':cid'] = (int)$classId;
                }
                if ($kw !== '') {
                    $sql .= " AND (v.student_code LIKE :kw1 OR v.full_name LIKE :kw2 OR v.email LIKE :kw3)";
                    $like = '%' . $kw . '%';
                    $params[':kw1'] = $like;
                    $params[':kw2'] = $like;
                    $params[':kw3'] = $like;
                }
                $sql .= " ORDER BY v.id ASC";
                $stmt = $this->conn->prepare($sql);
                $stmt->execute($params);
                return $stmt->fetchAll(PDO::FETCH_ASSOC);
            }

            $stmt = $this->conn->prepare("CALL sp_search_students(:kw, :cid)");
            $stmt->execute([
                ':kw'  => trim((string)$keyword),
                ':cid' => (int)$classId,
            ]);
            $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
            $stmt->closeCursor();
        }
        return $rows;
    }

    public function getAllClasses($role = 'admin', $teacherId = null)
    {
        if ($this->conn == null) {
            return [];
        }
        if ($role === 'teacher') {
            if (empty($teacherId)) {
                return [];
            }
            $stmt = $this->conn->prepare(
                "SELECT DISTINCT c.*
                 FROM classes c
                 INNER JOIN teaching_assignments ta ON ta.class_id = c.id
                 WHERE ta.teacher_id = :tid
                 ORDER BY c.class_code ASC"
            );
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        $stmt = $this->conn->query("SELECT * FROM classes ORDER BY class_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    private function resolveClassId($className)
    {
        if ($this->conn == null || empty($className)) {
            return null;
        }
        $stmt = $this->conn->prepare("SELECT id FROM classes WHERE class_code = :code OR class_name = :name LIMIT 1");
        $stmt->execute([':code' => trim($className), ':name' => trim($className)]);
        $id = $stmt->fetchColumn();
        return $id ? (int)$id : null;
    }

    public function studentCodeExists($studentCode, $excludeId = null)
    {
        if ($this->conn == null) {
            return false;
        }

        $sql = "SELECT COUNT(*) FROM students WHERE student_code = :code";
        $params = [':code' => $studentCode];
        if ($excludeId !== null) {
            $sql .= " AND id <> :id";
            $params[':id'] = $excludeId;
        }

        $stmt = $this->conn->prepare($sql);
        $stmt->execute($params);
        return (int)$stmt->fetchColumn() > 0;
    }

    public function addStudent(Student $student)
    {
        if ($this->conn == null) {
            return false;
        }

        $classId = $this->resolveClassId($student->getClassName());
        $sql = "INSERT INTO students (student_code, full_name, email, phone, class_id, class_name, date_of_birth, gender)
                VALUES (:student_code, :full_name, :email, :phone, :class_id, :class_name, :date_of_birth, :gender)";
        $stmt = $this->conn->prepare($sql);

        return $stmt->execute([
            ':student_code'  => strtoupper(trim($student->getStudentCode())),
            ':full_name'     => trim($student->getFullName()),
            ':email'         => $this->nullIfEmpty($student->getEmail()),
            ':phone'         => $this->nullIfEmpty($student->getPhone()),
            ':class_id'      => $classId,
            ':class_name'    => $this->nullIfEmpty($student->getClassName()),
            ':date_of_birth' => $this->nullIfEmpty($student->getDateOfBirth()),
            ':gender'        => $this->nullIfEmpty($student->getGender()),
        ]);
    }

    // [TV5 - Transaction] Dang ky sinh vien kem tao tai khoan dang nhap
    public function registerStudentWithAccount($studentCode, $fullName, $email, $plainPassword, $phone, $classId, $dob, $gender, $changedBy)
    {
        if ($this->conn == null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $hash = password_hash($plainPassword ?: 'student123', PASSWORD_BCRYPT);
        $stmt = $this->conn->prepare("CALL sp_tx_register_student_with_account(:code, :name, :email, :pass, :phone, :cid, :dob, :gender, :by)");
        $stmt->execute([
            ':code'   => strtoupper(trim($studentCode)),
            ':name'   => trim($fullName),
            ':email'  => strtolower(trim($email)),
            ':pass'   => $hash,
            ':phone'  => $this->nullIfEmpty($phone),
            ':cid'    => $classId ? (int)$classId : null,
            ':dob'    => $this->nullIfEmpty($dob),
            ':gender' => $this->nullIfEmpty($gender),
            ':by'     => $changedBy,
        ]);
        $stmt->closeCursor();
    }

    // [TV1 - Transaction] Chuyen lop sinh vien an toan
    public function transferStudentClass($studentId, $newClassId, $changedBy)
    {
        if ($this->conn == null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("CALL sp_tx_transfer_student_class(:sid, :cid, :by)");
        $stmt->execute([
            ':sid' => (int)$studentId,
            ':cid' => (int)$newClassId,
            ':by'  => $changedBy,
        ]);
        $stmt->closeCursor();
    }

    public function getStudentById($id)
    {
        if ($this->conn == null) {
            return null;
        }

        $stmt = $this->conn->prepare("SELECT * FROM students WHERE id = :id");
        $stmt->execute([':id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        return $row ? $this->rowToStudent($row) : null;
    }

    public function updateStudent(Student $student)
    {
        if ($this->conn == null) {
            return false;
        }

        $classId = $this->resolveClassId($student->getClassName());
        $sql = "UPDATE students
                SET student_code = :student_code, full_name = :full_name, email = :email, phone = :phone,
                    class_id = :class_id, class_name = :class_name, date_of_birth = :date_of_birth, gender = :gender
                WHERE id = :id";
        $stmt = $this->conn->prepare($sql);

        return $stmt->execute([
            ':id'            => $student->getId(),
            ':student_code'  => strtoupper(trim($student->getStudentCode())),
            ':full_name'     => trim($student->getFullName()),
            ':email'         => $this->nullIfEmpty($student->getEmail()),
            ':phone'         => $this->nullIfEmpty($student->getPhone()),
            ':class_id'      => $classId,
            ':class_name'    => $this->nullIfEmpty($student->getClassName()),
            ':date_of_birth' => $this->nullIfEmpty($student->getDateOfBirth()),
            ':gender'        => $this->nullIfEmpty($student->getGender()),
        ]);
    }

    public function deleteStudent($id)
    {
        if ($this->conn == null) {
            return false;
        }

        $stmt = $this->conn->prepare("DELETE FROM students WHERE id = :id");
        return $stmt->execute([':id' => $id]);
    }
}
