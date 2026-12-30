-- ============================================================================
-- 06_StoredProcedures.sql
-- 6 thủ tục nghiệp vụ và 2 thủ tục quản lý phiên
-- Giữ ngữ cảnh người gọi để xác minh vai trò SQL và phiên cá nhân.
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- [TV1 - Procedure 1] Tìm kiếm & lọc sinh viên theo từ khóa và lớp
CREATE OR ALTER PROCEDURE dbo.sp_search_students
    @p_keyword  NVARCHAR(100) = N'',
    @p_class_id INT           = 0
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

CREATE OR ALTER PROCEDURE dbo.sp_change_roster
    @section INT, @student INT, @remove BIT=0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @capacity INT, @subject INT, @term INT, @actor_id INT, @actor NVARCHAR(100);
    DECLARE @role VARCHAR(20), @self INT, @registration BIT;
    SELECT @actor_id=a.user_id,@actor=a.email,@role=a.role,@self=s.id
    FROM dbo.fn_session_user() a LEFT JOIN dbo.students s ON s.user_id=a.user_id;
    IF @role='student'
    BEGIN
        IF @student IS NOT NULL OR @self IS NULL THROW 50072,N'Chỉ được đăng ký cho chính mình.',1;
        SET @student=@self;
    END
    ELSE IF USER_NAME()<>'dbo' AND ISNULL(@role,'')<>'admin' THROW 50052,N'Phiên không hợp lệ.',1;
    BEGIN TRY
        BEGIN TRAN;
        SELECT @capacity=h.capacity,@subject=h.subject_id,@term=h.semester_id,@registration=k.registration_open
        FROM dbo.course_sections h WITH(UPDLOCK,HOLDLOCK)
        JOIN dbo.semesters k WITH(HOLDLOCK) ON h.semester_id=k.id
        WHERE h.id=@section AND k.status='open';
        IF @capacity IS NULL THROW 50051,N'Lớp học phần không tồn tại hoặc học kỳ đã khóa.',1;
        IF @role='student' AND @registration=0 THROW 50073,N'Đợt đăng ký đã đóng.',1;
        IF @remove=1
        BEGIN
            IF EXISTS(SELECT 1 FROM dbo.grades g JOIN dbo.enrollments e ON e.id=g.enrollment_id WHERE e.student_id=@student AND e.section_id=@section)
                THROW 50061,N'Không thể rút sinh viên đã có điểm.',1;
            DELETE dbo.enrollments WHERE section_id=@section AND student_id=@student;
            IF @@ROWCOUNT=0 THROW 50062,N'Sinh viên không thuộc lớp học phần.',1;
        END
        ELSE
        BEGIN
            IF EXISTS(SELECT 1 FROM dbo.enrollments e WITH(UPDLOCK,HOLDLOCK)
                      JOIN dbo.course_sections h ON h.id=e.section_id
                      WHERE e.student_id=@student AND h.subject_id=@subject AND h.semester_id=@term)
                THROW 50063,N'Sinh viên đã học môn này trong kỳ.',1;
            IF (SELECT COUNT(*) FROM dbo.enrollments WHERE section_id=@section)>=@capacity
                THROW 50064,N'Lớp học phần đã đủ sĩ số.',1;
            INSERT dbo.enrollments(section_id,student_id) VALUES(@section,@student);
        END
        INSERT dbo.audit_logs(table_name,action,record_id,new_value,user_id,changed_by)
        VALUES ('enrollments',IIF(@remove=1,'WITHDRAW','ENROLL'),@section,CONCAT('student_id=',@student),@actor_id,COALESCE(@actor,ORIGINAL_LOGIN()));
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- [TV2 - Procedure 2] Phân công giảng viên dạy môn học cho lớp trong học kỳ
CREATE OR ALTER PROCEDURE dbo.sp_assign_teacher_subject
    @p_teacher_id INT,
    @p_subject_id INT,
    @p_section_id   INT,
    @p_semester   VARCHAR(20) = '2025-1'
AS
BEGIN
    SET NOCOUNT ON;

    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.semesters WITH(HOLDLOCK) WHERE semester_code=@p_semester AND status='open')
            THROW 50051, N'Học kỳ không tồn tại hoặc đã khóa.', 1;


        IF NOT EXISTS (SELECT 1 FROM dbo.course_sections h WITH(HOLDLOCK) JOIN dbo.semesters k ON k.id=h.semester_id
                       WHERE h.id=@p_section_id AND k.semester_code=@p_semester AND h.subject_id=@p_subject_id)
            THROW 50060,N'Sai lớp học phần, môn học hoặc học kỳ.',1;
        IF EXISTS (
            SELECT 1
            FROM dbo.teaching_assignments
            WHERE teacher_id = @p_teacher_id
              AND section_id = @p_section_id
        )
        BEGIN
            THROW 50010, N'Phân công giảng dạy này đã tồn tại trong học kỳ!', 1;
        END

        INSERT INTO dbo.teaching_assignments (teacher_id, section_id) VALUES (@p_teacher_id, @p_section_id);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- [TV3 - Procedure 3] Thêm / cập nhật điểm có kiểm tra quyền giảng viên theo học kỳ & khóa điểm
CREATE OR ALTER PROCEDURE dbo.sp_upsert_grade
    @p_student_id INT,
    @p_subject_id INT,
    @p_semester   VARCHAR(20)  = '2025-1',
    @p_score      DECIMAL(4,2),
    @p_actor_role VARCHAR(20),
    @p_teacher_id INT          = NULL,
    @p_section_id INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_section_id INT         = NULL;
    DECLARE @v_enrollment_id INT;
    DECLARE @v_grade_id INT         = NULL;
    DECLARE @v_status   VARCHAR(20) = NULL;

    -- Không chấp nhận vai trò hoặc mã giảng viên tự khai qua tham số.
    IF USER_NAME() <> N'dbo' AND NOT EXISTS (
        SELECT 1 FROM dbo.fn_session_user()
        WHERE role=@p_actor_role AND (role='admin' OR (role='teacher' AND teacher_id=@p_teacher_id))
    )
        THROW 50052, N'Phiên đăng nhập không hợp lệ hoặc không khớp người nhập điểm.', 1;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.semesters WITH(HOLDLOCK) WHERE semester_code=@p_semester AND status='open')
            THROW 50051, N'Học kỳ không tồn tại hoặc đã khóa.', 1;


        IF @p_score < 0 OR @p_score > 10
            THROW 50011, N'Điểm số phải nằm trong khoảng từ 0 đến 10!', 1;

        SELECT @v_section_id=e.section_id,@v_enrollment_id=e.id
        FROM dbo.enrollments e WITH(HOLDLOCK)
        JOIN dbo.course_sections h WITH(HOLDLOCK) ON h.id=e.section_id
        JOIN dbo.semesters k ON k.id=h.semester_id
        WHERE e.student_id=@p_student_id AND h.subject_id=@p_subject_id AND k.semester_code=@p_semester;
        IF @v_section_id IS NULL OR (@p_section_id IS NOT NULL AND @p_section_id<>@v_section_id)
            THROW 50012,N'Sinh viên không thuộc lớp học phần đã chọn.',1;

        IF @p_actor_role = 'teacher'
        BEGIN
            IF @p_teacher_id IS NULL OR @v_section_id IS NULL
               OR dbo.fn_check_teacher_permission(@p_teacher_id, @p_subject_id, @v_section_id, @p_semester) = 0
            BEGIN
                THROW 50012, N'Giảng viên không được phân công giảng dạy môn học cho lớp của sinh viên này trong học kỳ!', 1;
            END
        END
        ELSE IF @p_actor_role <> 'admin'
        BEGIN
            THROW 50013, N'Tài khoản không có quyền nhập hoặc sửa điểm!', 1;
        END

        SELECT TOP 1 @v_grade_id = id, @v_status = status
        FROM dbo.grades WITH(UPDLOCK,HOLDLOCK)
        WHERE enrollment_id = @v_enrollment_id;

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
            INSERT INTO dbo.grades(enrollment_id,score,status)
            VALUES (@v_enrollment_id,@p_score,'open');
        END
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- [TV4 - Procedure 4] Báo cáo tổng hợp kết quả học tập theo lớp và học kỳ
CREATE OR ALTER PROCEDURE dbo.sp_get_class_report
    @p_class_id INT         = 0,
    @p_semester VARCHAR(20) = '2025-1'
AS
BEGIN
    SET NOCOUNT ON;
    SET @p_semester = LTRIM(RTRIM(ISNULL(@p_semester, '')));

    SELECT
        c.id AS class_id,
        c.section_code AS class_code,
        c.subject_name AS class_name,
        c.current_students,
        c.capacity AS max_students,
        COUNT(g.id) AS total_grade_entries,
        CAST(ISNULL(ROUND(AVG(g.score), 2), 0.00) AS DECIMAL(4,2)) AS avg_score,
        ISNULL(SUM(CASE WHEN g.score >= 8.00 THEN 1 ELSE 0 END), 0) AS excellent_count,
        ISNULL(SUM(CASE WHEN g.score >= 4.00 THEN 1 ELSE 0 END), 0) AS passed_count,
        ISNULL(SUM(CASE WHEN g.score < 4.00 THEN 1 ELSE 0 END), 0)  AS failed_count
    FROM dbo.v_sections c
    LEFT JOIN dbo.v_visible_grades g ON g.section_id=c.id
    WHERE (@p_semester='' OR c.semester=@p_semester) AND (ISNULL(@p_class_id,0)=0 OR c.id=@p_class_id)
    GROUP BY c.id,c.section_code,c.subject_name,c.current_students,c.capacity
    ORDER BY c.section_code;
END;
GO

-- [TV5 - Procedure 5] Lấy bảng điểm & hồ sơ cá nhân của đúng sinh viên đang đăng nhập
-- Chỉ nhận danh tính từ phiên còn hiệu lực.
CREATE OR ALTER PROCEDURE dbo.sp_get_student_transcript
    @p_user_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF USER_NAME() <> N'dbo' AND NOT EXISTS (SELECT 1 FROM dbo.fn_session_user() WHERE user_id=@p_user_id AND role='student')
        THROW 50015, N'Không được phép truy xuất bảng điểm của sinh viên khác!', 1;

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
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_caller_id INT, @v_caller_email NVARCHAR(100);
    SELECT @v_caller_id=user_id,@v_caller_email=email FROM dbo.fn_session_user() WHERE user_id=@p_user_id;
    IF USER_NAME() <> N'dbo' AND @v_caller_email IS NULL
        THROW 50017, N'Bạn chỉ được phép đổi mật khẩu cho chính tài khoản của mình!', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.users WHERE id=@p_user_id)
        THROW 50016, N'Tài khoản cần đổi mật khẩu không tồn tại!', 1;

    UPDATE dbo.users
    SET password = @p_new_pass_hash
    WHERE id = @p_user_id;

    INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
    VALUES ('users', 'CHANGE_PASSWORD', @p_user_id, N'***', N'PASSWORD_UPDATED', @v_caller_id, COALESCE(@v_caller_email, ORIGINAL_LOGIN()));
END;
GO

-- Chỉ user_auth có quyền cấp và thu hồi phiên sau khi PHP xác minh mật khẩu.
CREATE OR ALTER PROCEDURE dbo.sp_open_session @user_id INT, @token VARCHAR(64)
AS
BEGIN
    SET NOCOUNT ON;
    IF @token IS NULL OR LEN(@token)<>64 THROW 50050, N'Mã phiên không hợp lệ.', 1;
    DELETE FROM dbo.app_sessions WHERE expires_at <= SYSUTCDATETIME();
    INSERT dbo.app_sessions(token_hash,user_id,expires_at)
    VALUES(HASHBYTES('SHA2_256',@token),@user_id,DATEADD(HOUR,8,SYSUTCDATETIME()));
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_close_session @token VARCHAR(64)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.app_sessions WHERE token_hash=HASHBYTES('SHA2_256',@token);
END;
GO

-- Giáo vụ mở học kỳ, tạo năm học nếu đây là học kỳ đầu tiên của năm đó.
CREATE OR ALTER PROCEDURE dbo.sp_create_semester
    @year INT, @term TINYINT, @start_date DATE=NULL, @end_date DATE=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF USER_NAME()<>'dbo' AND NOT EXISTS(SELECT 1 FROM dbo.fn_session_user() WHERE role='admin')
        THROW 50052,N'Cần phiên giáo vụ hợp lệ.',1;
    IF @year NOT BETWEEN 1000 AND 9998 OR @term NOT BETWEEN 1 AND 3 OR @end_date<@start_date
        THROW 50068,N'Năm học, học kỳ hoặc khoảng ngày không hợp lệ.',1;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.academic_years WITH(UPDLOCK,HOLDLOCK) WHERE id=@year)
            INSERT dbo.academic_years(id) VALUES(@year);
        IF EXISTS (SELECT 1 FROM dbo.semesters WITH(UPDLOCK,HOLDLOCK) WHERE academic_year_id=@year AND term_no=@term)
            THROW 50069,N'Học kỳ này đã tồn tại trong năm học.',1;
        INSERT dbo.semesters(academic_year_id,term_no,semester_name,start_date,end_date)
        SELECT @year,@term,CONCAT(IIF(@term=3,N'Học kỳ hè',CONCAT(N'Học kỳ ',@term)),N' năm học ',year_code),@start_date,@end_date
        FROM dbo.academic_years WHERE id=@year;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_set_registration @term INT,@enabled BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @uid INT,@email NVARCHAR(100);
    SELECT @uid=user_id,@email=email FROM dbo.fn_session_user() WHERE role='admin';
    IF @uid IS NULL THROW 50052,N'Cần phiên giáo vụ hợp lệ.',1;
    BEGIN TRAN;
    UPDATE dbo.semesters SET registration_open=@enabled
    WHERE id=@term AND status='open' AND registration_open<>@enabled;
    IF @@ROWCOUNT<>1 THROW 50074,N'Học kỳ đã khóa hoặc trạng thái đã thay đổi. Vui lòng tải lại.',1;
    INSERT dbo.audit_logs(table_name,action,record_id,user_id,changed_by)
    VALUES('semesters',IIF(@enabled=1,'OPEN_REGISTRATION','CLOSE_REGISTRATION'),@term,@uid,@email);
    COMMIT;
END;
GO
