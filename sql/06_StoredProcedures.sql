-- ============================================================================
-- 06_StoredProcedures.sql
-- 6 Stored Procedures nghiệp vụ & bảo mật (TV1 -> TV5 + đổi mật khẩu)
-- Sử dụng SET NOCOUNT ON và WITH EXECUTE AS OWNER để đảm bảo RBAC chặt chẽ
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- [TV1 - Procedure 1] Tìm kiếm & lọc sinh viên theo từ khóa và lớp
CREATE OR ALTER PROCEDURE dbo.sp_search_students
    @p_keyword  NVARCHAR(100) = N'',
    @p_class_id INT           = 0
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;
    SET @p_keyword = LTRIM(RTRIM(ISNULL(@p_keyword, N'')));

    SELECT *
    FROM dbo.v_student_overview
    WHERE (@p_class_id IS NULL OR @p_class_id = 0 OR class_id = @p_class_id)
      AND (
          @p_keyword = N''
          OR student_code LIKE N'%' + @p_keyword + N'%'
          OR full_name    LIKE N'%' + @p_keyword + N'%'
          OR email        LIKE N'%' + @p_keyword + N'%'
          OR class_code   LIKE N'%' + @p_keyword + N'%'
      )
    ORDER BY id ASC;
END;
GO

-- [TV2 - Procedure 2] Phân công giảng viên dạy môn học cho lớp trong học kỳ
CREATE OR ALTER PROCEDURE dbo.sp_assign_teacher_subject
    @p_teacher_id INT,
    @p_subject_id INT,
    @p_class_id   INT,
    @p_semester   VARCHAR(20) = '2025-1'
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;

    IF @p_semester IS NULL OR LTRIM(RTRIM(@p_semester)) = ''
        SET @p_semester = '2025-1';

    IF EXISTS (
        SELECT 1
        FROM dbo.teaching_assignments
        WHERE teacher_id = @p_teacher_id
          AND subject_id = @p_subject_id
          AND class_id   = @p_class_id
          AND semester   = @p_semester
    )
    BEGIN
        THROW 50010, N'Phân công giảng dạy này đã tồn tại trong học kỳ!', 1;
    END

    INSERT INTO dbo.teaching_assignments (teacher_id, subject_id, class_id, semester)
    VALUES (@p_teacher_id, @p_subject_id, @p_class_id, @p_semester);
END;
GO

-- [TV3 - Procedure 3] Thêm / cập nhật điểm có kiểm tra quyền giảng viên theo học kỳ & khóa điểm
CREATE OR ALTER PROCEDURE dbo.sp_upsert_grade
    @p_student_id INT,
    @p_subject_id INT,
    @p_semester   VARCHAR(20)  = '2025-1',
    @p_score      DECIMAL(4,2),
    @p_actor_role VARCHAR(20),
    @p_teacher_id INT          = NULL
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_class_id INT         = NULL;
    DECLARE @v_grade_id INT         = NULL;
    DECLARE @v_status   VARCHAR(20) = NULL;

    IF @p_semester IS NULL OR LTRIM(RTRIM(@p_semester)) = ''
        SET @p_semester = '2025-1';

    IF @p_score < 0 OR @p_score > 10
        THROW 50011, N'Điểm số phải nằm trong khoảng từ 0 đến 10!', 1;

    SELECT TOP 1 @v_class_id = class_id
    FROM dbo.students
    WHERE id = @p_student_id;

    IF @p_actor_role = 'teacher'
    BEGIN
        IF @p_teacher_id IS NULL OR @v_class_id IS NULL
           OR dbo.fn_check_teacher_permission(@p_teacher_id, @p_subject_id, @v_class_id, @p_semester) = 0
        BEGIN
            THROW 50012, N'Giảng viên không được phân công giảng dạy môn học cho lớp của sinh viên này trong học kỳ!', 1;
        END
    END
    ELSE IF @p_actor_role <> 'admin'
    BEGIN
        THROW 50013, N'Tài khoản không có quyền nhập hoặc sửa điểm!', 1;
    END

    SELECT TOP 1 @v_grade_id = id, @v_status = status
    FROM dbo.grades
    WHERE student_id = @p_student_id
      AND subject_id = @p_subject_id
      AND semester   = @p_semester;

    IF @v_grade_id IS NOT NULL
    BEGIN
        IF @v_status = 'locked'
            THROW 50014, N'Điểm môn học này đã bị khóa, không thể chỉnh sửa!', 1;

        UPDATE dbo.grades
        SET score = @p_score, updated_at = SYSDATETIME()
        WHERE id = @v_grade_id;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.grades (student_id, subject_id, semester, score, status)
        VALUES (@p_student_id, @p_subject_id, @p_semester, @p_score, 'open');
    END
END;
GO

-- [TV4 - Procedure 4] Báo cáo tổng hợp kết quả học tập theo lớp và học kỳ
CREATE OR ALTER PROCEDURE dbo.sp_get_class_report
    @p_class_id INT         = 0,
    @p_semester VARCHAR(20) = '2025-1'
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;
    SET @p_semester = LTRIM(RTRIM(ISNULL(@p_semester, '')));

    SELECT
        c.id AS class_id,
        c.class_code,
        c.class_name,
        c.current_students,
        c.max_students,
        COUNT(g.id) AS total_grade_entries,
        CAST(ISNULL(ROUND(AVG(g.score), 2), 0.00) AS DECIMAL(4,2)) AS avg_score,
        ISNULL(SUM(CASE WHEN g.score >= 8.00 THEN 1 ELSE 0 END), 0) AS excellent_count,
        ISNULL(SUM(CASE WHEN g.score >= 4.00 THEN 1 ELSE 0 END), 0) AS passed_count,
        ISNULL(SUM(CASE WHEN g.score < 4.00 THEN 1 ELSE 0 END), 0)  AS failed_count
    FROM dbo.classes c
    LEFT JOIN dbo.students s ON s.class_id = c.id
    LEFT JOIN dbo.grades   g ON g.student_id = s.id
        AND (@p_semester = '' OR g.semester = @p_semester)
    WHERE (@p_class_id IS NULL OR @p_class_id = 0 OR c.id = @p_class_id)
    GROUP BY c.id, c.class_code, c.class_name, c.current_students, c.max_students
    ORDER BY c.class_code ASC;
END;
GO

-- [TV5 - Procedure 5] Lấy bảng điểm & hồ sơ cá nhân của đúng sinh viên đang đăng nhập
-- Xác minh danh tính bằng ORIGINAL_LOGIN() và SESSION_CONTEXT(N'app_current_user')
CREATE OR ALTER PROCEDURE dbo.sp_get_student_transcript
    @p_user_id INT
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_user_email   NVARCHAR(100) = NULL;
    DECLARE @v_session_user NVARCHAR(100) = CAST(SESSION_CONTEXT(N'app_current_user') AS NVARCHAR(100));

    SELECT TOP 1 @v_user_email = email
    FROM dbo.users
    WHERE id = @p_user_id;

    IF ORIGINAL_LOGIN() = N'studyhub_student'
    BEGIN
        IF @v_session_user IS NULL OR @v_user_email IS NULL
           OR LOWER(@v_session_user) <> LOWER(@v_user_email)
        BEGIN
            THROW 50015, N'Không được phép truy xuất bảng điểm của sinh viên khác!', 1;
        END
    END

    -- Result Set 1: Bảng điểm cá nhân của đúng sinh viên
    SELECT *
    FROM dbo.v_grade_details
    WHERE student_user_id = @p_user_id
    ORDER BY semester DESC, subject_code ASC;

    -- Result Set 2: Hồ sơ tổng quan (GPA, tín chỉ, ngày sinh, giới tính, SĐT)
    SELECT TOP 1
        id, user_id, student_code, full_name, email, phone,
        date_of_birth, gender,
        class_id, class_code, class_full_name, total_subjects, earned_credits, gpa
    FROM dbo.v_student_overview
    WHERE user_id = @p_user_id;
END;
GO

-- [TV5 - Procedure 6] Đổi mật khẩu cá nhân bảo mật (xác minh chính chủ ở tầng SQL Server)
CREATE OR ALTER PROCEDURE dbo.sp_change_user_password
    @p_user_id       INT,
    @p_new_pass_hash NVARCHAR(255),
    @p_changed_by    NVARCHAR(100) = NULL
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_target_email NVARCHAR(100) = NULL;
    DECLARE @v_caller_email NVARCHAR(100) = COALESCE(
        NULLIF(CAST(SESSION_CONTEXT(N'app_current_user') AS NVARCHAR(100)), N''),
        NULLIF(@p_changed_by, N'')
    );

    SELECT TOP 1 @v_target_email = email
    FROM dbo.users
    WHERE id = @p_user_id;

    IF @v_target_email IS NULL
        THROW 50016, N'Tài khoản cần đổi mật khẩu không tồn tại!', 1;

    -- Khi kết nối bằng tài khoản sinh viên hoặc giảng viên, chỉ được đổi mật khẩu của chính mình
    IF ORIGINAL_LOGIN() IN (N'studyhub_student', N'studyhub_teacher')
    BEGIN
        IF @v_caller_email IS NULL OR LOWER(@v_caller_email) <> LOWER(@v_target_email)
            THROW 50017, N'Bạn chỉ được phép đổi mật khẩu cho chính tài khoản của mình!', 1;
    END

    UPDATE dbo.users
    SET password = @p_new_pass_hash
    WHERE id = @p_user_id;

    INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
    VALUES ('users', 'CHANGE_PASSWORD', @p_user_id, N'***', N'PASSWORD_UPDATED', COALESCE(@v_caller_email, ORIGINAL_LOGIN()));
END;
GO
