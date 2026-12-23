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
    DECLARE @v_actor          NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @v_old_class_id = class_id, @v_old_class_code = class_name
        FROM dbo.students WITH (UPDLOCK, ROWLOCK)
        WHERE id = @p_student_id;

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
        SET class_id = @p_new_class_id, class_name = @v_new_class_code
        WHERE id = @p_student_id;

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
        VALUES (
            'students',
            'TRANSFER_CLASS',
            @p_student_id,
            N'class=' + COALESCE(@v_old_class_code, N'NONE'),
            N'class=' + @v_new_class_code,
            @v_actor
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
    DECLARE @v_actor NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @v_code = code, @v_name = name
        FROM dbo.subjects WITH (UPDLOCK, ROWLOCK)
        WHERE id = @p_subject_id;

        IF @v_code IS NULL
            THROW 50034, N'Không tìm thấy môn học cần xóa!', 1;

        DELETE FROM dbo.teaching_assignments WHERE subject_id = @p_subject_id;
        DELETE FROM dbo.subjects             WHERE id = @p_subject_id;

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
        VALUES ('subjects', 'DELETE_SUBJECT', @p_subject_id, @v_code + N' - ' + @v_name, N'DELETED', @v_actor);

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
    @p_teacher_id INT           = NULL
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
    DECLARE @v_class_id   INT;
    DECLARE @v_grade_id   INT;
    DECLARE @v_count      INT = 0;
    DECLARE @v_actor      NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());

    -- Không chấp nhận vai trò hoặc mã giảng viên tự khai qua tham số.
    IF USER_NAME() <> N'dbo' AND NOT EXISTS (
        SELECT 1 FROM dbo.fn_session_user()
        WHERE role=@p_actor_role AND (role='admin' OR (role='teacher' AND teacher_id=@p_teacher_id))
    )
        THROW 50052, N'Phiên đăng nhập không hợp lệ hoặc không khớp người nhập điểm.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.semesters WHERE semester_code=@p_semester AND status='open')
        THROW 50051, N'Học kỳ không tồn tại hoặc đã khóa.', 1;


    SELECT @v_actor=email FROM dbo.fn_session_user();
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
                SET @v_class_id   = NULL;
                SELECT TOP 1 @v_student_id = id, @v_class_id = class_id
                FROM dbo.students
                WHERE student_code = @v_code;

                IF @v_student_id IS NULL
                    THROW 50039, N'Tồn tại mã sinh viên không hợp lệ trong danh sách! Đã hủy toàn bộ lượt nhập.', 1;

                IF @p_actor_role = 'teacher'
                BEGIN
                    IF @p_teacher_id IS NULL OR @v_class_id IS NULL
                       OR dbo.fn_check_teacher_permission(@p_teacher_id, @p_subject_id, @v_class_id, @p_semester) = 0
                    BEGIN
                        THROW 50040, N'Giảng viên không được phân công giảng dạy môn học cho lớp của sinh viên trong học kỳ này! Đã hủy toàn bộ.', 1;
                    END
                END

                SET @v_grade_id = NULL;
                SELECT TOP 1 @v_grade_id = id
                FROM dbo.grades
                WHERE student_id = @v_student_id
                  AND subject_id = @p_subject_id
                  AND semester   = @p_semester;

                IF @v_grade_id IS NOT NULL
                BEGIN
                    UPDATE dbo.grades
                    SET score = @v_score, updated_at = SYSDATETIME()
                    WHERE id = @v_grade_id;
                END
                ELSE
                BEGIN
                    INSERT INTO dbo.grades (student_id, subject_id, semester, score, status)
                    VALUES (@v_student_id, @p_subject_id, @p_semester, @v_score, 'open');
                END

                SET @v_count = @v_count + 1;
            END
        END

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
        VALUES (
            'grades',
            'BATCH_IMPORT',
            @p_subject_id,
            NULL,
            CONCAT(N'Imported ', @v_count, N' grades for semester ', @p_semester),
            @v_actor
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
    DECLARE @v_actor    NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());

    IF @p_semester IS NULL OR LTRIM(RTRIM(@p_semester)) = ''
        THROW 50041, N'Vui lòng chọn học kỳ cần chốt điểm!', 1;

    EXEC sys.sp_set_session_context @key = N'app_current_user', @value = @v_actor;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM dbo.semesters WITH (XLOCK,HOLDLOCK)
                       WHERE semester_code=@p_semester AND status='open')
            THROW 50051, N'Học kỳ không tồn tại hoặc đã khóa.', 1;

        SELECT @v_affected = COUNT(*)
        FROM dbo.grades WITH (UPDLOCK)
        WHERE semester = @p_semester AND status = 'open';

        IF @v_affected = 0
            THROW 50042, N'Không có bản ghi điểm nào đang mở trong học kỳ này để khóa!', 1;

        UPDATE dbo.grades
        SET status = 'locked', updated_at = SYSDATETIME()
        WHERE semester = @p_semester AND status = 'open';

        UPDATE dbo.semesters SET status='locked', locked_at=SYSDATETIME(), locked_by=@v_actor
        WHERE semester_code=@p_semester;

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
        VALUES (
            'grades',
            'LOCK_SEMESTER',
            NULL,
            CONCAT(N'semester=', @p_semester, N', open_count=', @v_affected),
            N'status=locked',
            @v_actor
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
    DECLARE @v_actor        NVARCHAR(100) = COALESCE(NULLIF(@p_changed_by, N''), ORIGINAL_LOGIN());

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

        INSERT INTO dbo.students (user_id, student_code, full_name, email, phone, class_id, class_name, date_of_birth, gender)
        VALUES (
            @v_user_id,
            UPPER(LTRIM(RTRIM(@p_student_code))),
            LTRIM(RTRIM(@p_full_name)),
            LOWER(LTRIM(RTRIM(@p_email))),
            @p_phone,
            @p_class_id,
            @v_class_code,
            @p_date_of_birth,
            @p_gender
        );

        SET @v_student_id = SCOPE_IDENTITY();

        INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
        VALUES (
            'students',
            'REGISTER_WITH_ACCOUNT',
            @v_student_id,
            NULL,
            CONCAT(N'student_code=', UPPER(LTRIM(RTRIM(@p_student_code))), N', user_id=', @v_user_id, N', class=', COALESCE(@v_class_code, N'NONE')),
            @v_actor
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
