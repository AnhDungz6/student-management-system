-- ============================================================================
-- 04_Functions.sql
-- 5 Scalar Functions (TV1 -> TV5) viết bằng T-SQL
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- [TV1 - Function 1] Đếm số sinh viên hiện tại trong một lớp
CREATE OR ALTER FUNCTION dbo.fn_count_students_in_class(@p_class_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @v_total INT = 0;
    SELECT @v_total = COUNT(*)
    FROM dbo.students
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
    FROM dbo.grades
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
    FROM dbo.grades g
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
    @p_class_id   INT,
    @p_semester   VARCHAR(20)
)
RETURNS BIT
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM dbo.teaching_assignments
        WHERE teacher_id = @p_teacher_id
          AND subject_id = @p_subject_id
          AND class_id   = @p_class_id
          AND (@p_semester IS NULL OR LTRIM(RTRIM(@p_semester)) = '' OR semester = @p_semester)
    )
        RETURN 1;

    RETURN 0;
END;
GO
