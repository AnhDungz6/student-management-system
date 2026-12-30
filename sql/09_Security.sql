-- ============================================================================
-- 09_Security.sql
-- Mô hình phân quyền bảo mật SQL Server 2022:
--   4 Login : studyhub_admin, studyhub_teacher, studyhub_student, studyhub_auth
--   4 User  : user_admin,     user_teacher,     user_student,     user_auth
--   4 Role  : role_admin,     role_teacher,     role_student,     role_auth
-- Nguyên tắc an toàn:
--   - KHÔNG tự động đổi mật khẩu Login nếu Login đã tồn tại trên máy.
--   - Khi chạy qua setup.bat, setup_database.ps1 tự điền mật khẩu từ file .env cục bộ.
--   - Nếu chạy thủ công trên SSMS, hãy đổi 4 mật khẩu mẫu bên dưới cho khớp với file .env.
-- ============================================================================
USE master;
GO

DECLARE @p_admin_pass   NVARCHAR(128) = N'__STUDYHUB_ADMIN_PASS__';
DECLARE @p_teacher_pass NVARCHAR(128) = N'__STUDYHUB_TEACHER_PASS__';
DECLARE @p_student_pass NVARCHAR(128) = N'__STUDYHUB_STUDENT_PASS__';
DECLARE @p_auth_pass    NVARCHAR(128) = N'__STUDYHUB_AUTH_PASS__';

-- Không khởi tạo tài khoản bằng mật khẩu công khai khi chạy trực tiếp từ SSMS.
IF (SUSER_ID(N'studyhub_admin') IS NULL AND LEFT(@p_admin_pass, 2)=N'__')
   OR (SUSER_ID(N'studyhub_teacher') IS NULL AND LEFT(@p_teacher_pass, 2)=N'__')
   OR (SUSER_ID(N'studyhub_student') IS NULL AND LEFT(@p_student_pass, 2)=N'__')
   OR (SUSER_ID(N'studyhub_auth') IS NULL AND LEFT(@p_auth_pass, 2)=N'__')
    THROW 50054, N'Chạy setup.bat để tạo Login bằng mật khẩu riêng của máy.', 1;

DECLARE @sql NVARCHAR(MAX);

IF SUSER_ID(N'studyhub_admin') IS NULL
BEGIN
    SET @sql = N'CREATE LOGIN [studyhub_admin] WITH PASSWORD = ' + QUOTENAME(@p_admin_pass, '''') + N', CHECK_POLICY = OFF, DEFAULT_DATABASE = [StudyHub_HQTCSDL];';
    EXEC sp_executesql @sql;
END
ELSE
    PRINT N'[INFO] Login studyhub_admin da ton tai - giu nguyen mat khau hien co.';

IF SUSER_ID(N'studyhub_teacher') IS NULL
BEGIN
    SET @sql = N'CREATE LOGIN [studyhub_teacher] WITH PASSWORD = ' + QUOTENAME(@p_teacher_pass, '''') + N', CHECK_POLICY = OFF, DEFAULT_DATABASE = [StudyHub_HQTCSDL];';
    EXEC sp_executesql @sql;
END
ELSE
    PRINT N'[INFO] Login studyhub_teacher da ton tai - giu nguyen mat khau hien co.';

IF SUSER_ID(N'studyhub_student') IS NULL
BEGIN
    SET @sql = N'CREATE LOGIN [studyhub_student] WITH PASSWORD = ' + QUOTENAME(@p_student_pass, '''') + N', CHECK_POLICY = OFF, DEFAULT_DATABASE = [StudyHub_HQTCSDL];';
    EXEC sp_executesql @sql;
END
ELSE
    PRINT N'[INFO] Login studyhub_student da ton tai - giu nguyen mat khau hien co.';

IF SUSER_ID(N'studyhub_auth') IS NULL
BEGIN
    SET @sql = N'CREATE LOGIN [studyhub_auth] WITH PASSWORD = ' + QUOTENAME(@p_auth_pass, '''') + N', CHECK_POLICY = OFF, DEFAULT_DATABASE = [StudyHub_HQTCSDL];';
    EXEC sp_executesql @sql;
END
ELSE
    PRINT N'[INFO] Login studyhub_auth da ton tai - giu nguyen mat khau hien co.';
GO

USE StudyHub_HQTCSDL;
GO

-- 2. Tạo 4 Database Role
IF DATABASE_PRINCIPAL_ID(N'role_admin')   IS NULL CREATE ROLE role_admin;
IF DATABASE_PRINCIPAL_ID(N'role_teacher') IS NULL CREATE ROLE role_teacher;
IF DATABASE_PRINCIPAL_ID(N'role_student') IS NULL CREATE ROLE role_student;
IF DATABASE_PRINCIPAL_ID(N'role_auth')    IS NULL CREATE ROLE role_auth;
GO

-- 3. Tạo 4 Database User ánh xạ với Login và gán vào Role tương ứng
IF DATABASE_PRINCIPAL_ID(N'user_admin')   IS NULL CREATE USER user_admin   FOR LOGIN [studyhub_admin];
IF DATABASE_PRINCIPAL_ID(N'user_teacher') IS NULL CREATE USER user_teacher FOR LOGIN [studyhub_teacher];
IF DATABASE_PRINCIPAL_ID(N'user_student') IS NULL CREATE USER user_student FOR LOGIN [studyhub_student];
IF DATABASE_PRINCIPAL_ID(N'user_auth')    IS NULL CREATE USER user_auth    FOR LOGIN [studyhub_auth];

IF IS_ROLEMEMBER(N'role_admin', N'user_admin') <> 1 ALTER ROLE role_admin ADD MEMBER user_admin;
IF IS_ROLEMEMBER(N'role_teacher', N'user_teacher') <> 1 ALTER ROLE role_teacher ADD MEMBER user_teacher;
IF IS_ROLEMEMBER(N'role_student', N'user_student') <> 1 ALTER ROLE role_student ADD MEMBER user_student;
IF IS_ROLEMEMBER(N'role_auth', N'user_auth') <> 1 ALTER ROLE role_auth ADD MEMBER user_auth;
GO

-- ============================================================================
-- 4. PHÂN QUYỀN CHI TIẾT CHO TỪNG ROLE (GRANT / DENY)
-- ============================================================================

-- 4.1. role_admin: Toàn quyền nghiệp vụ trên schema dbo của StudyHub_HQTCSDL
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::dbo TO role_admin;
GO

-- 4.2. role_auth: Xác thực và quản lý phiên qua thủ tục, cấm ghi trực tiếp
GRANT SELECT ON dbo.users    TO role_auth;
GRANT SELECT ON dbo.teachers TO role_auth;
GRANT SELECT ON dbo.students TO role_auth;

DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO role_auth;
DENY SELECT ON dbo.grades     TO role_auth;
DENY SELECT ON dbo.audit_logs TO role_auth;
GO

-- 4.3. role_teacher: Chỉ đọc bảng nghiệp vụ & View; ghi điểm BẮT BUỘC đi qua Stored Procedure
DENY SELECT ON dbo.students TO role_teacher;
GRANT SELECT ON dbo.classes              TO role_teacher;
GRANT SELECT ON dbo.subjects             TO role_teacher;
GRANT SELECT ON dbo.teachers             TO role_teacher;
DENY SELECT ON dbo.teaching_assignments TO role_teacher;
GRANT SELECT ON dbo.v_section_assignments TO role_teacher;
GRANT SELECT ON dbo.v_sections TO role_teacher,role_student;
GRANT SELECT ON dbo.v_roster TO role_teacher;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.enrollments TO role_teacher,role_student;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.course_sections TO role_teacher,role_student;
DENY INSERT, UPDATE, DELETE ON dbo.enrollments TO role_admin;
DENY SELECT ON dbo.grades TO role_teacher;

GRANT SELECT ON dbo.v_student_overview    TO role_teacher;
GRANT SELECT ON dbo.v_subject_statistics  TO role_teacher;
GRANT SELECT ON dbo.v_grade_details       TO role_teacher;
GRANT SELECT ON dbo.v_student_gpa_ranking TO role_teacher;

GRANT EXECUTE ON dbo.fn_count_students_in_class  TO role_teacher;
GRANT EXECUTE ON dbo.fn_get_subject_pass_rate    TO role_teacher;
GRANT EXECUTE ON dbo.fn_score_to_letter          TO role_teacher;
GRANT EXECUTE ON dbo.fn_calc_student_gpa         TO role_teacher;
GRANT EXECUTE ON dbo.fn_check_teacher_permission TO role_teacher;

GRANT EXECUTE ON dbo.sp_search_students        TO role_teacher;
GRANT EXECUTE ON dbo.sp_upsert_grade           TO role_teacher;
GRANT EXECUTE ON dbo.sp_get_class_report       TO role_teacher;
GRANT EXECUTE ON dbo.sp_tx_batch_import_grades TO role_teacher;
GRANT EXECUTE ON dbo.sp_change_user_password   TO role_teacher;

DENY INSERT, UPDATE, DELETE ON dbo.grades     TO role_teacher;
DENY INSERT, UPDATE, DELETE ON dbo.students   TO role_teacher;
DENY INSERT, UPDATE, DELETE ON dbo.subjects   TO role_teacher;
DENY INSERT, UPDATE, DELETE ON dbo.classes    TO role_teacher;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.users      TO role_teacher;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.audit_logs TO role_teacher;
GO

-- 4.4. role_student: Nguyên tắc quyền tối thiểu (lọc theo phiên tại View và SP)
GRANT SELECT  ON dbo.v_subject_statistics      TO role_student;
GRANT EXECUTE ON dbo.fn_score_to_letter        TO role_student;
GRANT EXECUTE ON dbo.fn_calc_student_gpa       TO role_student;
GRANT EXECUTE ON dbo.sp_get_student_transcript TO role_student;
GRANT EXECUTE ON dbo.sp_change_user_password   TO role_student;

DENY SELECT, INSERT, UPDATE, DELETE ON dbo.users              TO role_student;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.audit_logs         TO role_student;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.students           TO role_student;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.grades             TO role_student;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.teachers           TO role_student;
DENY SELECT ON dbo.v_grade_details       TO role_student;
DENY SELECT ON dbo.v_student_overview    TO role_student;
DENY SELECT ON dbo.v_student_gpa_ranking TO role_student;
DENY SELECT ON dbo.v_audit_log_report    TO role_student;
GO

-- Giữ chuỗi sở hữu dbo, chỉ cho phép cấp phiên qua tài khoản xác thực.
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.app_sessions TO role_admin,role_teacher,role_student,role_auth;
DENY EXECUTE ON dbo.sp_open_session TO role_admin,role_teacher,role_student;
DENY EXECUTE ON dbo.sp_close_session TO role_admin,role_teacher,role_student;
GRANT EXECUTE ON dbo.sp_open_session TO role_auth;
GRANT EXECUTE ON dbo.sp_close_session TO role_auth;
GRANT SELECT ON dbo.fn_session_user TO role_teacher, role_student;
GRANT SELECT ON dbo.v_visible_students TO role_teacher;
GRANT SELECT ON dbo.v_visible_grades TO role_teacher;
GRANT SELECT ON dbo.semesters TO role_teacher;
DENY INSERT, UPDATE, DELETE ON dbo.semesters TO role_admin;
DENY INSERT, UPDATE, DELETE ON dbo.academic_years TO role_admin;
GO

GRANT SELECT ON dbo.v_registration TO role_student;
GRANT EXECUTE ON dbo.sp_change_roster TO role_student;
GO
