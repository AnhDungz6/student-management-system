-- ============================================================================
-- 04_Functions.sql
-- 5 hàm vô hướng, 1 hàm trả bảng và 2 View giới hạn phạm vi dữ liệu
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- Tài khoản SQL dùng chung theo vai trò. Xác minh người cụ thể qua phiên do user_auth cấp.
CREATE OR ALTER FUNCTION dbo.fn_session_user()
RETURNS TABLE AS RETURN (
    SELECT u.id AS user_id, u.role, u.email, t.id AS teacher_id
    FROM dbo.app_sessions a
    JOIN dbo.users u ON u.id=a.user_id
    LEFT JOIN dbo.teachers t ON t.user_id=u.id
    WHERE a.token_hash=HASHBYTES('SHA2_256', CONVERT(VARCHAR(64), SESSION_CONTEXT(N'app_token')))
      AND a.expires_at > SYSUTCDATETIME()
      AND USER_NAME()=CONCAT(N'user_',u.role)
);
GO

-- Chỉ công bố lớp học phần thuộc phiên đăng nhập hiện tại.
CREATE OR ALTER VIEW dbo.v_sections AS
SELECT h.id,h.section_code,h.section_code AS class_code,m.name AS class_name,h.capacity AS max_students,
       k.semester_code AS semester,k.id AS semester_id,k.academic_year_id,k.term_no,h.subject_id,m.code AS subject_code,m.name AS subject_name,
       h.capacity, k.status, (SELECT COUNT(*) FROM dbo.enrollments e WHERE e.section_id=h.id) AS current_students
FROM dbo.course_sections h JOIN dbo.subjects m ON m.id=h.subject_id
JOIN dbo.semesters k ON k.id=h.semester_id
WHERE USER_NAME() IN ('dbo','user_admin') OR EXISTS (
    SELECT 1 FROM dbo.fn_session_user() a WHERE
    (a.role='teacher' AND EXISTS(SELECT 1 FROM dbo.teaching_assignments t WHERE t.section_id=h.id AND t.teacher_id=a.teacher_id))
    OR (a.role='student' AND EXISTS(SELECT 1 FROM dbo.enrollments e JOIN dbo.students s ON s.id=e.student_id
                                   WHERE e.section_id=h.id AND s.user_id=a.user_id))
);
GO
CREATE OR ALTER VIEW dbo.v_section_assignments AS
SELECT t.id,t.teacher_id,t.section_id,h.subject_id,k.semester_code AS semester
FROM dbo.teaching_assignments t JOIN dbo.course_sections h ON h.id=t.section_id
JOIN dbo.semesters k ON k.id=h.semester_id
WHERE USER_NAME() IN ('dbo','user_admin') OR EXISTS(
    SELECT 1 FROM dbo.fn_session_user() a WHERE a.role='teacher' AND a.teacher_id=t.teacher_id);
GO
CREATE OR ALTER VIEW dbo.v_roster AS
SELECT e.id AS enrollment_id,e.section_id,h.subject_id,h.semester,e.student_id,h.section_code,s.student_code,s.full_name,s.class_id,c.class_code
FROM dbo.enrollments e JOIN dbo.students s ON s.id=e.student_id
JOIN dbo.v_sections h ON h.id=e.section_id LEFT JOIN dbo.classes c ON c.id=s.class_id
WHERE USER_NAME() IN ('dbo','user_admin','user_teacher') OR EXISTS (
    SELECT 1 FROM dbo.fn_session_user() a WHERE a.role='student' AND a.user_id=s.user_id);
GO
CREATE OR ALTER VIEW dbo.v_visible_students AS
SELECT s.* FROM dbo.students s
WHERE USER_NAME() IN ('dbo','user_admin') OR EXISTS (
    SELECT 1 FROM dbo.fn_session_user() a WHERE a.role='student' AND a.user_id=s.user_id)
    OR EXISTS (SELECT 1 FROM dbo.v_roster r WHERE r.student_id=s.id);
GO
CREATE OR ALTER VIEW dbo.v_visible_grades AS
SELECT g.id,g.enrollment_id,r.student_id,r.subject_id,r.semester,g.score,g.status,g.updated_at,
       r.section_id,r.section_code
FROM dbo.grades g JOIN dbo.v_roster r ON r.enrollment_id=g.enrollment_id;
GO

-- [TV1 - Function 1] Đếm số sinh viên hiện tại trong một lớp
CREATE OR ALTER FUNCTION dbo.fn_count_students_in_class(@p_class_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @v_total INT = 0;
    SELECT @v_total = COUNT(*)
    FROM dbo.v_visible_students
    WHERE class_id = @p_class_id;
    RETURN ISNULL(@v_total, 0);
END;
GO

-- [TV2 - Function 2] Tính tỷ lệ qua môn (%) của một môn học (điểm >= 4.0)
CREATE OR ALTER FUNCTION dbo.fn_get_subject_pass_rate(@p_subject_id INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @v_total  INT = 0;
    DECLARE @v_passed INT = 0;

    SELECT
        @v_total  = COUNT(*),
        @v_passed = ISNULL(SUM(CASE WHEN score >= 4.00 THEN 1 ELSE 0 END), 0)
    FROM dbo.v_visible_grades
    WHERE subject_id = @p_subject_id;

    IF @v_total = 0
        RETURN 0.00;

    RETURN CAST(ROUND((CAST(@v_passed AS DECIMAL(10,4)) / @v_total) * 100.0, 2) AS DECIMAL(5,2));
END;
GO

-- [TV3 - Function 3] Quy đổi điểm thang 10 sang điểm chữ (A, B+, B, C+, C, D+, D, F)
CREATE OR ALTER FUNCTION dbo.fn_score_to_letter(@p_score DECIMAL(4,2))
RETURNS VARCHAR(2)
AS
BEGIN
    IF @p_score IS NULL RETURN '-';
    IF @p_score >= 8.50 RETURN 'A';
    IF @p_score >= 8.00 RETURN 'B+';
    IF @p_score >= 7.00 RETURN 'B';
    IF @p_score >= 6.50 RETURN 'C+';
    IF @p_score >= 5.50 RETURN 'C';
    IF @p_score >= 5.00 RETURN 'D+';
    IF @p_score >= 4.00 RETURN 'D';
    RETURN 'F';
END;
GO

-- [TV4 - Function 4] Tính GPA trung bình tích lũy có trọng số tín chỉ của sinh viên
CREATE OR ALTER FUNCTION dbo.fn_calc_student_gpa(@p_student_id INT)
RETURNS DECIMAL(4,2)
AS
BEGIN
    DECLARE @v_weighted_sum  DECIMAL(12,2) = 0.00;
    DECLARE @v_total_credits INT           = 0;

    SELECT
        @v_weighted_sum  = ISNULL(SUM(g.score * sub.credits), 0.00),
        @v_total_credits = ISNULL(SUM(sub.credits), 0)
    FROM dbo.v_visible_grades g
    INNER JOIN dbo.subjects sub ON sub.id = g.subject_id
    WHERE g.student_id = @p_student_id;

    IF @v_total_credits = 0
        RETURN 0.00;

    RETURN CAST(ROUND(@v_weighted_sum / @v_total_credits, 2) AS DECIMAL(4,2));
END;
GO

-- [TV5 - Function 5] Kiểm tra giảng viên có quyền nhập/sửa điểm cho môn, lớp & học kỳ không
CREATE OR ALTER FUNCTION dbo.fn_check_teacher_permission(
    @p_teacher_id INT,
    @p_subject_id INT,
    @p_section_id   INT,
    @p_semester   VARCHAR(20)
)
RETURNS BIT
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM dbo.teaching_assignments t WITH(HOLDLOCK)
        JOIN dbo.course_sections h WITH(HOLDLOCK) ON h.id=t.section_id
        JOIN dbo.semesters k ON k.id=h.semester_id
        WHERE teacher_id = @p_teacher_id
          AND (USER_NAME() IN ('dbo','user_admin') OR EXISTS(SELECT 1 FROM dbo.fn_session_user() a WHERE a.teacher_id=@p_teacher_id AND a.role='teacher'))
          AND subject_id = @p_subject_id
          AND section_id   = @p_section_id
          AND k.semester_code = @p_semester
    )
        RETURN 1;

    RETURN 0;
END;
GO
