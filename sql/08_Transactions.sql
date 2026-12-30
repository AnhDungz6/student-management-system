-- ============================================================================
-- 08_Transactions.sql
-- 5 Transactions đóng gói trong Stored Procedure (TV1 -> TV5)
-- Sử dụng chuẩn T-SQL: SET XACT_ABORT ON + BEGIN TRY / BEGIN TRANSACTION / CATCH ROLLBACK
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- [TV1 - Transaction 1] Chuyển lớp sinh viên (UPDLOCK kiểm tra sĩ số + đổi lớp + ghi log)
CREATE OR ALTER PROCEDURE dbo.sp_tx_transfer_student_class
    @p_student_id   INT,
    @p_new_class_id INT,
    @p_changed_by   NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @v_old_class_id   INT          = NULL;
    DECLARE @v_old_class_code NVARCHAR(50) = NULL;
    DECLARE @v_new_class_code NVARCHAR(50) = NULL;
    DECLARE @v_cur_students   INT          = 0;
    DECLARE @v_max_students   INT          = 0;
    DECLARE @v_actor_id INT, @v_actor NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());
    SELECT @v_actor_id=user_id, @v_actor=email FROM dbo.fn_session_user();

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @v_old_class_id = s.class_id, @v_old_class_code = c.class_code
        FROM dbo.students s WITH (UPDLOCK, ROWLOCK)
        LEFT JOIN dbo.classes c ON c.id = s.class_id
        WHERE s.id = @p_student_id;

        IF @@ROWCOUNT = 0
            THROW 50030, N'Không tìm thấy sinh viên cần chuyển lớp!', 1;

        IF @v_old_class_id = @p_new_class_id
            THROW 50031, N'Sinh viên đang thuộc lớp này rồi!', 1;

        SELECT
            @v_new_class_code = class_code,
            @v_cur_students   = current_students,
            @v_max_students   = max_students
        FROM dbo.classes WITH (UPDLOCK, ROWLOCK)
        WHERE id = @p_new_class_id;

        IF @v_new_class_code IS NULL
            THROW 50032, N'Lớp đích không tồn tại!', 1;

        IF @v_cur_students >= @v_max_students
            THROW 50033, N'Lớp đích đã đạt sĩ số tối đa, không thể chuyển lớp!', 1;

        UPDATE dbo.students
        SET class_id = @p_new_class_id
        WHERE id = @p_student_id;

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
        VALUES (
            'students',
            'TRANSFER_CLASS',
            @p_student_id,
            N'class=' + COALESCE(@v_old_class_code, N'NONE'),
            N'class=' + @v_new_class_code,
            @v_actor_id, @v_actor
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- [TV2 - Transaction 2] Xóa môn học an toàn (xóa phân công + xóa môn + ghi log; lỗi -> ROLLBACK)
CREATE OR ALTER PROCEDURE dbo.sp_tx_delete_subject_safe
    @p_subject_id INT,
    @p_changed_by NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @v_code  VARCHAR(50)   = NULL;
    DECLARE @v_name  NVARCHAR(100) = NULL;
    DECLARE @v_actor_id INT, @v_actor NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());
    SELECT @v_actor_id=user_id, @v_actor=email FROM dbo.fn_session_user();

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @v_code = code, @v_name = name
        FROM dbo.subjects WITH (UPDLOCK, ROWLOCK)
        WHERE id = @p_subject_id;

        IF @v_code IS NULL
            THROW 50034, N'Không tìm thấy môn học cần xóa!', 1;

        IF EXISTS (SELECT 1 FROM dbo.grades g JOIN dbo.enrollments e ON e.id=g.enrollment_id JOIN dbo.course_sections h ON h.id=e.section_id WHERE h.subject_id=@p_subject_id)
            THROW 50020,N'Môn học đã có điểm.',1;
        IF EXISTS (SELECT 1 FROM dbo.enrollments e JOIN dbo.course_sections h ON h.id=e.section_id WHERE h.subject_id=@p_subject_id)
            THROW 50065,N'Môn học đang có sinh viên tham gia.',1;
        DELETE a FROM dbo.teaching_assignments a JOIN dbo.course_sections h ON h.id=a.section_id WHERE h.subject_id=@p_subject_id;
        DELETE FROM dbo.course_sections WHERE subject_id=@p_subject_id;
        DELETE FROM dbo.subjects             WHERE id = @p_subject_id;

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
        VALUES ('subjects', 'DELETE_SUBJECT', @p_subject_id, @v_code + N' - ' + @v_name, N'DELETED', @v_actor_id, @v_actor);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- [TV3 - Transaction 3] Nhập điểm hàng loạt "SV001:8.5;SV002:9.0" (kiểm tra phân công GV theo học kỳ; 1 dòng lỗi -> ROLLBACK cả mẻ)
CREATE OR ALTER PROCEDURE dbo.sp_tx_batch_import_grades
    @p_subject_id INT,
    @p_semester   VARCHAR(20)   = '2025-1',
    @p_payload    NVARCHAR(MAX),
    @p_changed_by NVARCHAR(100) = NULL,
    @p_actor_role VARCHAR(20)   = 'admin',
    @p_teacher_id INT           = NULL,
    @p_section_id INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @v_rest       NVARCHAR(MAX);
    DECLARE @v_item       NVARCHAR(100);
    DECLARE @v_sep_pos    INT;
    DECLARE @v_colon_pos  INT;
    DECLARE @v_code       VARCHAR(50);
    DECLARE @v_score_str  NVARCHAR(30);
    DECLARE @v_score      DECIMAL(4,2);
    DECLARE @v_student_id INT;
    DECLARE @v_row_section_id INT;
    DECLARE @v_count      INT = 0;
    DECLARE @v_actor_id INT, @v_actor NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());
    SELECT @v_actor_id=user_id, @v_actor=email FROM dbo.fn_session_user();

    -- Không chấp nhận vai trò hoặc mã giảng viên tự khai qua tham số.
    IF USER_NAME() <> N'dbo' AND NOT EXISTS (
        SELECT 1 FROM dbo.fn_session_user()
        WHERE role=@p_actor_role AND (role='admin' OR (role='teacher' AND teacher_id=@p_teacher_id))
    )
        THROW 50052, N'Phiên đăng nhập không hợp lệ hoặc không khớp người nhập điểm.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.semesters WHERE semester_code=@p_semester AND status='open')
        THROW 50051, N'Học kỳ không tồn tại hoặc đã khóa.', 1;


    IF @p_actor_role NOT IN ('admin', 'teacher')
        THROW 50035, N'Tài khoản không có quyền nhập điểm hàng loạt!', 1;

    IF @p_payload IS NULL OR LTRIM(RTRIM(@p_payload)) = N''
        THROW 50036, N'Dữ liệu nhập điểm hàng loạt đang trống!', 1;

    EXEC sys.sp_set_session_context @key = N'app_current_user', @value = @v_actor;

    SET @v_rest = LTRIM(RTRIM(@p_payload));

    BEGIN TRY
        BEGIN TRANSACTION;

        WHILE LEN(@v_rest) > 0
        BEGIN
            SET @v_sep_pos = CHARINDEX(N';', @v_rest);
            IF @v_sep_pos > 0
            BEGIN
                SET @v_item = LTRIM(RTRIM(LEFT(@v_rest, @v_sep_pos - 1)));
                SET @v_rest = LTRIM(RTRIM(SUBSTRING(@v_rest, @v_sep_pos + 1, LEN(@v_rest))));
            END
            ELSE
            BEGIN
                SET @v_item = LTRIM(RTRIM(@v_rest));
                SET @v_rest = N'';
            END

            IF LEN(@v_item) > 0
            BEGIN
                SET @v_colon_pos = CHARINDEX(N':', @v_item);
                IF @v_colon_pos = 0
                    THROW 50037, N'Sai định dạng! Mỗi mục phải có dạng MaSV:Diem (ví dụ SV001:8.5).', 1;

                SET @v_code      = UPPER(LTRIM(RTRIM(LEFT(@v_item, @v_colon_pos - 1))));
                SET @v_score_str = LTRIM(RTRIM(SUBSTRING(@v_item, @v_colon_pos + 1, LEN(@v_item))));
                SET @v_score     = TRY_CAST(@v_score_str AS DECIMAL(4,2));

                IF @v_score IS NULL OR @v_score < 0 OR @v_score > 10
                    THROW 50038, N'Giá trị điểm phải nằm từ 0 đến 10! Đã hủy toàn bộ lượt nhập.', 1;

                SET @v_student_id = NULL;
                SELECT TOP 1 @v_student_id = id
                FROM dbo.students
                WHERE student_code = @v_code;

                IF @v_student_id IS NULL
                    THROW 50039, N'Tồn tại mã sinh viên không hợp lệ trong danh sách! Đã hủy toàn bộ lượt nhập.', 1;

                -- Web cố định một lớp. Khi bỏ trống lớp trên SSMS, tra lại theo từng sinh viên.
                SET @v_row_section_id = @p_section_id;
                IF @v_row_section_id IS NULL
                    SELECT @v_row_section_id=e.section_id FROM dbo.enrollments e WITH(HOLDLOCK)
                    JOIN dbo.course_sections h ON h.id=e.section_id JOIN dbo.semesters k ON k.id=h.semester_id
                    WHERE e.student_id=@v_student_id AND h.subject_id=@p_subject_id AND k.semester_code=@p_semester;

                EXEC dbo.sp_upsert_grade @v_student_id,@p_subject_id,@p_semester,@v_score,
                                         @p_actor_role,@p_teacher_id,@v_row_section_id;
                SET @v_count = @v_count + 1;
            END
        END

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
        VALUES (
            'grades',
            'BATCH_IMPORT',
            @p_subject_id,
            NULL,
            CONCAT(N'Imported ', @v_count, N' grades for semester ', @p_semester),
            @v_actor_id, @v_actor
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- [TV4 - Transaction 4] Chốt & khóa toàn bộ điểm của một học kỳ
CREATE OR ALTER PROCEDURE dbo.sp_tx_lock_semester_grades
    @p_semester   VARCHAR(20),
    @p_changed_by NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @v_affected INT = 0;
    DECLARE @v_actor_id INT, @v_actor NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());
    SELECT @v_actor_id=user_id, @v_actor=email FROM dbo.fn_session_user();

    IF @p_semester IS NULL OR LTRIM(RTRIM(@p_semester)) = ''
        THROW 50041, N'Vui lòng chọn học kỳ cần chốt điểm!', 1;

    EXEC sys.sp_set_session_context @key = N'app_current_user', @value = @v_actor;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM dbo.semesters WITH (XLOCK,HOLDLOCK)
                       WHERE semester_code=@p_semester AND status='open')
            THROW 50051, N'Học kỳ không tồn tại hoặc đã khóa.', 1;

        UPDATE g SET status = 'locked', updated_at = SYSDATETIME()
        FROM dbo.grades g JOIN dbo.enrollments e ON e.id=g.enrollment_id
        JOIN dbo.course_sections h ON h.id=e.section_id JOIN dbo.semesters k ON k.id=h.semester_id
        WHERE k.semester_code=@p_semester AND g.status='open';
        SET @v_affected=@@ROWCOUNT;
        IF @v_affected = 0
            THROW 50042, N'Không có bản ghi điểm nào đang mở trong học kỳ này để khóa!', 1;

        UPDATE dbo.semesters SET status='locked', registration_open=0, locked_at=SYSDATETIME(), locked_by=@v_actor
        WHERE semester_code=@p_semester;

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
        VALUES (
            'grades',
            'LOCK_SEMESTER',
            NULL,
            CONCAT(N'semester=', @p_semester, N', open_count=', @v_affected),
            N'status=locked',
            @v_actor_id, @v_actor
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- [TV5 - Transaction 5] Tạo sinh viên mới đồng thời tạo tài khoản đăng nhập (users + students + audit_logs)
CREATE OR ALTER PROCEDURE dbo.sp_tx_register_student_with_account
    @p_student_code  VARCHAR(50),
    @p_full_name     NVARCHAR(100),
    @p_email         NVARCHAR(100),
    @p_password_hash NVARCHAR(255),
    @p_phone         VARCHAR(20)   = NULL,
    @p_class_id      INT           = NULL,
    @p_date_of_birth DATE          = NULL,
    @p_gender        NVARCHAR(10)  = N'Nam',
    @p_changed_by    NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @v_user_id      INT;
    DECLARE @v_student_id   INT;
    DECLARE @v_class_code   NVARCHAR(50)  = NULL;
    DECLARE @v_cur_students INT           = 0;
    DECLARE @v_max_students INT           = 0;
    DECLARE @v_actor_id INT, @v_actor NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());
    SELECT @v_actor_id=user_id, @v_actor=email FROM dbo.fn_session_user();

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @p_class_id IS NOT NULL AND @p_class_id > 0
        BEGIN
            SELECT
                @v_class_code   = class_code,
                @v_cur_students = current_students,
                @v_max_students = max_students
            FROM dbo.classes WITH (UPDLOCK, ROWLOCK)
            WHERE id = @p_class_id;

            IF @v_class_code IS NULL
                THROW 50043, N'Lớp học được chọn không tồn tại!', 1;

            IF @v_cur_students >= @v_max_students
                THROW 50044, N'Lớp học đã đạt sĩ số tối đa!', 1;
        END
        ELSE
        BEGIN
            SET @p_class_id = NULL;
        END

        INSERT INTO dbo.users (fullname, email, password, role)
        VALUES (LTRIM(RTRIM(@p_full_name)), LOWER(LTRIM(RTRIM(@p_email))), @p_password_hash, 'student');

        SET @v_user_id = SCOPE_IDENTITY();

        INSERT INTO dbo.students (user_id, student_code, full_name, email, phone, class_id, date_of_birth, gender)
        VALUES (
            @v_user_id,
            UPPER(LTRIM(RTRIM(@p_student_code))),
            LTRIM(RTRIM(@p_full_name)),
            LOWER(LTRIM(RTRIM(@p_email))),
            @p_phone,
            @p_class_id,
            @p_date_of_birth,
            @p_gender
        );

        SET @v_student_id = SCOPE_IDENTITY();

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
        VALUES (
            'students',
            'REGISTER_WITH_ACCOUNT',
            @v_student_id,
            NULL,
            CONCAT(N'student_code=', UPPER(LTRIM(RTRIM(@p_student_code))), N', user_id=', @v_user_id, N', class=', COALESCE(@v_class_code, N'NONE')),
            @v_actor_id, @v_actor
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
