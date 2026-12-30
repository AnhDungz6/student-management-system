<?php

require_once APP_ROOT . '/app/libs/DbConnection.php';
require_once APP_ROOT . '/app/models/Student.php';

class StudentService
{
    private $db;
    private $conn;

    public function __construct()
    {
        $this->db   = new DbConnection();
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
            $row['class_id'],
            $row['date_of_birth'],
            $row['gender'],
            $row['class_code'] ?? null
        );
    }

    public function getAllStudents()
    {
        $students = [];
        if ($this->conn != null) {
            $stmt = $this->conn->query("SELECT * FROM dbo.v_student_overview ORDER BY id ASC");
            if ($stmt) {
                while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
                    $students[] = $this->rowToStudent($row);
                }
            }
        }
        return $students;
    }

    // [TV1 - SP] Tìm kiếm & lọc sinh viên (fail-closed cho giảng viên)
    public function searchStudents($keyword = '', $classId = 0, $role = 'admin', $teacherId = null)
    {
        $rows = [];
        if ($this->conn != null) {
            if ($role === 'teacher') {
                if (empty($teacherId)) {
                    return [];
                }
                $kw  = trim((string)$keyword);
                $sql = "SELECT v.*
                        FROM dbo.v_student_overview v
                        WHERE EXISTS (SELECT 1 FROM dbo.v_roster r
                            WHERE r.student_id=v.id AND (:allSections=0 OR r.section_id=:section))";
                $params = [':allSections'=>(int)$classId, ':section'=>(int)$classId];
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

            $stmt = $this->conn->prepare("EXEC dbo.sp_search_students :kw, :cid");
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
                 FROM dbo.v_sections c
                 INNER JOIN dbo.v_section_assignments ta ON ta.section_id = c.id
                 WHERE ta.teacher_id = :tid
                 ORDER BY c.class_code ASC"
            );
            $stmt->execute([':tid' => (int)$teacherId]);
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }
        $stmt = $this->conn->query("SELECT * FROM dbo.classes ORDER BY class_code ASC");
        return $stmt ? $stmt->fetchAll(PDO::FETCH_ASSOC) : [];
    }

    public function studentCodeExists($studentCode, $excludeId = null)
    {
        if ($this->conn == null) {
            return false;
        }

        $sql    = "SELECT COUNT(*) FROM dbo.students WHERE student_code = :code";
        $params = [':code' => $studentCode];
        if ($excludeId !== null) {
            $sql .= " AND id <> :id";
            $params[':id'] = (int)$excludeId;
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

        $sql     = "INSERT INTO dbo.students (student_code, full_name, email, phone, class_id, date_of_birth, gender)
                    VALUES (:student_code, :full_name, :email, :phone, :class_id, :date_of_birth, :gender)";
        $stmt    = $this->conn->prepare($sql);

        return $stmt->execute([
            ':student_code'  => strtoupper(trim($student->getStudentCode())),
            ':full_name'     => trim($student->getFullName()),
            ':email'         => $this->nullIfEmpty($student->getEmail()),
            ':phone'         => $this->nullIfEmpty($student->getPhone()),
            ':class_id'      => $student->getClassId(),
            ':date_of_birth' => $this->nullIfEmpty($student->getDateOfBirth()),
            ':gender'        => $this->nullIfEmpty($student->getGender()),
        ]);
    }

    // [TV5 - Transaction] Đăng ký sinh viên kèm tạo tài khoản đăng nhập
    public function registerStudentWithAccount($studentCode, $fullName, $email, $plainPassword, $phone, $classId, $dob, $gender, $changedBy)
    {
        if ($this->conn == null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $hash = password_hash($plainPassword ?: 'student123', PASSWORD_BCRYPT);
        $stmt = $this->conn->prepare("EXEC dbo.sp_tx_register_student_with_account :code, :name, :email, :pass, :phone, :cid, :dob, :gender, :by");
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

    // [TV1 - Transaction] Chuyển lớp sinh viên an toàn
    public function transferStudentClass($studentId, $newClassId, $changedBy)
    {
        if ($this->conn == null) {
            throw new RuntimeException('Không thể kết nối cơ sở dữ liệu.');
        }
        $stmt = $this->conn->prepare("EXEC dbo.sp_tx_transfer_student_class :sid, :cid, :by");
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

        $stmt = $this->conn->prepare("SELECT s.*, c.class_code FROM dbo.students s
            LEFT JOIN dbo.classes c ON c.id = s.class_id WHERE s.id = :id");
        $stmt->execute([':id' => (int)$id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        return $row ? $this->rowToStudent($row) : null;
    }

    public function updateStudent(Student $student)
    {
        if ($this->conn == null) {
            return false;
        }

        $sql     = "UPDATE dbo.students
                    SET student_code = :student_code, full_name = :full_name, email = :email, phone = :phone,
                        class_id = :class_id, date_of_birth = :date_of_birth, gender = :gender
                    WHERE id = :id";
        $stmt    = $this->conn->prepare($sql);

        return $stmt->execute([
            ':id'            => (int)$student->getId(),
            ':student_code'  => strtoupper(trim($student->getStudentCode())),
            ':full_name'     => trim($student->getFullName()),
            ':email'         => $this->nullIfEmpty($student->getEmail()),
            ':phone'         => $this->nullIfEmpty($student->getPhone()),
            ':class_id'      => $student->getClassId(),
            ':date_of_birth' => $this->nullIfEmpty($student->getDateOfBirth()),
            ':gender'        => $this->nullIfEmpty($student->getGender()),
        ]);
    }

    public function deleteStudent($id)
    {
        if ($this->conn == null) {
            return false;
        }

        $stmt = $this->conn->prepare("DELETE FROM dbo.students WHERE id = :id");
        return $stmt->execute([':id' => (int)$id]);
    }
}
