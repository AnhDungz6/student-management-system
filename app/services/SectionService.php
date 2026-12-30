<?php
require_once APP_ROOT . '/app/libs/DbConnection.php';

class SectionService
{
    private $conn;
    public function __construct()
    {
        $this->conn = (new DbConnection())->getConnection();
        if (!$this->conn) throw new RuntimeException('Không thể kết nối SQL Server.');
    }

    // SQL xác định phạm vi bằng phiên, không nhận mã giảng viên từ trình duyệt.
    public function all()
    {
        return $this->conn->query("SELECT * FROM dbo.v_sections ORDER BY semester DESC,section_code")->fetchAll(PDO::FETCH_ASSOC);
    }

    public function find($id)
    {
        $stmt = $this->conn->prepare("SELECT * FROM dbo.v_sections WHERE id=?");
        $stmt->execute([(int)$id]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    public function roster($id = 0)
    {
        $stmt = $this->conn->prepare("SELECT r.*,g.id AS grade_id
            FROM dbo.v_roster r LEFT JOIN dbo.v_visible_grades g
            ON g.enrollment_id=r.enrollment_id
            WHERE (?=0 OR r.section_id=?) ORDER BY r.student_code");
        $stmt->execute([$id,$id]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    // Loại cả sinh viên đã học cùng môn ở lớp khác của kỳ này.
    public function eligibleStudents($sectionId)
    {
        $stmt = $this->conn->prepare("SELECT s.id, s.student_code, s.full_name, c.class_code
            FROM dbo.students s
            LEFT JOIN dbo.classes c ON c.id = s.class_id
            CROSS JOIN dbo.v_sections h
            WHERE h.id = ? AND h.status = 'open' AND h.current_students < h.capacity
              AND NOT EXISTS (
                  SELECT 1 FROM dbo.enrollments e JOIN dbo.course_sections other ON other.id=e.section_id
                  WHERE e.student_id=s.id AND other.subject_id=h.subject_id AND other.semester_id=h.semester_id
              )
            ORDER BY s.student_code");
        $stmt->execute([(int)$sectionId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function create($code,$subject,$term,$capacity)
    {
        $code = strtoupper(trim($code));
        if (!preg_match('/^[A-Z0-9][A-Z0-9_-]{1,59}$/D',$code) || $capacity < 1) {
            throw new InvalidArgumentException('Kiểm tra sĩ số và mã lớp học phần (2–60 ký tự, dùng chữ không dấu, số, dấu gạch ngang hoặc gạch dưới).');
        }
        $stmt = $this->conn->prepare("SET NOCOUNT ON;
            DECLARE @created TABLE (id INT);
            INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity)
            OUTPUT inserted.id INTO @created
            SELECT ?,m.id,k.id,? FROM dbo.subjects m CROSS JOIN dbo.semesters k WITH(HOLDLOCK)
            WHERE m.id=? AND k.semester_code=? AND k.status='open';
            SELECT id FROM @created");
        $stmt->execute([$code,$capacity,$subject,$term]);
        $id = $stmt->fetchColumn();
        if (!$id) throw new InvalidArgumentException('Chọn môn học và học kỳ đang mở.');
        return (int)$id;
    }

    public function registrationTerms()
    {
        return $this->conn->query("SELECT id,semester_code,registration_open FROM dbo.semesters
            WHERE status='open' ORDER BY semester_code DESC")->fetchAll(PDO::FETCH_ASSOC);
    }

    public function setRegistration($term, $enabled)
    {
        $stmt = $this->conn->prepare("EXEC dbo.sp_set_registration ?,?");
        $stmt->execute([(int)$term, (int)$enabled]);
        $stmt->closeCursor();
    }

    public function catalog()
    {
        return $this->conn->query("SELECT * FROM dbo.v_registration
            ORDER BY semester DESC, subject_code, section_code")->fetchAll(PDO::FETCH_ASSOC);
    }

    public function registerSelf($section, $remove)
    {
        $stmt = $this->conn->prepare("EXEC dbo.sp_change_roster ?,NULL,?");
        $stmt->execute([(int)$section, (int)$remove]);
        $stmt->closeCursor();
    }

    public function changeRoster($id,$student,$remove)
    {
        $stmt = $this->conn->prepare("EXEC dbo.sp_change_roster ?,?,?");
        $stmt->execute([$id,$student,(int)$remove]);
        $stmt->closeCursor();
    }
}
