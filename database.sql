-- ============================================================================
-- 01_CreateDatabase.sql
-- Khởi tạo cơ sở dữ liệu StudyHub_HQTCSDL an toàn (KHÔNG xóa CSDL nếu đã tồn tại)
-- Muốn xóa & khởi tạo lại từ đầu, sử dụng script reset_database.bat
-- ============================================================================
USE master;
GO

IF DB_ID(N'StudyHub_HQTCSDL') IS NULL
BEGIN
    CREATE DATABASE StudyHub_HQTCSDL
        COLLATE Vietnamese_100_CI_AS_SC_UTF8;
    PRINT N'[OK] Da tao moi CSDL StudyHub_HQTCSDL.';
END
ELSE
BEGIN
    PRINT N'[INFO] CSDL StudyHub_HQTCSDL da ton tai - giu nguyen du lieu hien co.';
END
GO

USE StudyHub_HQTCSDL;
GO


-- ============================================================================
-- 02_CreateTables.sql
-- Thiết kế 8 bảng chuẩn hóa (idempotent: chỉ tạo nếu bảng chưa tồn tại)
-- ============================================================================
USE StudyHub_HQTCSDL;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Bảng users
IF OBJECT_ID(N'dbo.users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.users (
        id         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        fullname   NVARCHAR(100)     NOT NULL,
        email      NVARCHAR(100)     NOT NULL CONSTRAINT uq_users_email UNIQUE,
        password   NVARCHAR(255)     NOT NULL,
        role       VARCHAR(20)       NOT NULL CONSTRAINT df_users_role DEFAULT 'student'
                   CONSTRAINT chk_users_role CHECK (role IN ('admin', 'teacher', 'student')),
        created_at DATETIME2(0)      NOT NULL CONSTRAINT df_users_created_at DEFAULT SYSDATETIME()
    );
END
GO

-- 2. Bảng teachers
IF OBJECT_ID(N'dbo.teachers', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.teachers (
        id           INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id      INT               NULL,
        teacher_code VARCHAR(50)       NOT NULL CONSTRAINT uq_teachers_code UNIQUE,
        full_name    NVARCHAR(100)     NOT NULL,
        email        NVARCHAR(100)     NULL,
        department   NVARCHAR(100)     NOT NULL CONSTRAINT df_teachers_dept DEFAULT N'Công nghệ thông tin',
        CONSTRAINT fk_teachers_users
            FOREIGN KEY (user_id) REFERENCES dbo.users(id) ON DELETE SET NULL
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_teachers_user_id' AND object_id = OBJECT_ID(N'dbo.teachers'))
    CREATE UNIQUE INDEX uq_teachers_user_id ON dbo.teachers(user_id) WHERE user_id IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_teachers_email' AND object_id = OBJECT_ID(N'dbo.teachers'))
    CREATE UNIQUE INDEX uq_teachers_email   ON dbo.teachers(email)   WHERE email IS NOT NULL;
GO

-- 3. Bảng classes
IF OBJECT_ID(N'dbo.classes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.classes (
        id               INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        class_code       VARCHAR(50)       NOT NULL CONSTRAINT uq_classes_code UNIQUE,
        class_name       NVARCHAR(100)     NOT NULL,
        max_students     INT               NOT NULL CONSTRAINT df_classes_max DEFAULT 50
                         CONSTRAINT chk_classes_max CHECK (max_students > 0),
        current_students INT               NOT NULL CONSTRAINT df_classes_cur DEFAULT 0
                         CONSTRAINT chk_classes_current CHECK (current_students >= 0),
        advisor_id       INT               NULL,
        CONSTRAINT fk_classes_advisor
            FOREIGN KEY (advisor_id) REFERENCES dbo.teachers(id) ON DELETE NO ACTION
    );
END
GO

-- 4. Bảng students
IF OBJECT_ID(N'dbo.students', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.students (
        id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id       INT               NULL,
        student_code  VARCHAR(50)       NOT NULL CONSTRAINT uq_students_code UNIQUE,
        full_name     NVARCHAR(100)     NOT NULL,
        email         NVARCHAR(100)     NULL,
        phone         VARCHAR(20)       NULL,
        class_id      INT               NULL,
        class_name    NVARCHAR(50)      NULL,
        date_of_birth DATE              NULL,
        gender        NVARCHAR(10)      NULL,
        CONSTRAINT fk_students_users
            FOREIGN KEY (user_id) REFERENCES dbo.users(id) ON DELETE SET NULL,
        CONSTRAINT fk_students_classes
            FOREIGN KEY (class_id) REFERENCES dbo.classes(id) ON DELETE SET NULL
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_students_user_id' AND object_id = OBJECT_ID(N'dbo.students'))
    CREATE UNIQUE INDEX uq_students_user_id ON dbo.students(user_id) WHERE user_id IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'idx_students_class_id' AND object_id = OBJECT_ID(N'dbo.students'))
    CREATE INDEX idx_students_class_id      ON dbo.students(class_id);
GO

-- 5. Bảng subjects
IF OBJECT_ID(N'dbo.subjects', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.subjects (
        id      INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        code    VARCHAR(50)       NOT NULL CONSTRAINT uq_subjects_code UNIQUE,
        name    NVARCHAR(100)     NOT NULL,
        credits INT               NOT NULL
                CONSTRAINT chk_subjects_credits CHECK (credits > 0 AND credits <= 15)
    );
END
GO

-- 6. Bảng teaching_assignments
IF OBJECT_ID(N'dbo.teaching_assignments', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.teaching_assignments (
        id         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        teacher_id INT               NOT NULL,
        subject_id INT               NOT NULL,
        class_id   INT               NOT NULL,
        semester   VARCHAR(20)       NOT NULL CONSTRAINT df_ta_semester DEFAULT '2025-1',
        CONSTRAINT uq_teaching_assignment UNIQUE (teacher_id, subject_id, class_id, semester),
        CONSTRAINT fk_ta_teacher FOREIGN KEY (teacher_id) REFERENCES dbo.teachers(id) ON DELETE CASCADE,
        CONSTRAINT fk_ta_subject FOREIGN KEY (subject_id) REFERENCES dbo.subjects(id) ON DELETE CASCADE,
        CONSTRAINT fk_ta_class   FOREIGN KEY (class_id)   REFERENCES dbo.classes(id)  ON DELETE CASCADE
    );
END
GO

-- 7. Bảng grades
IF OBJECT_ID(N'dbo.grades', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.grades (
        id         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        student_id INT               NOT NULL,
        subject_id INT               NOT NULL,
        semester   VARCHAR(20)       NOT NULL CONSTRAINT df_grades_semester DEFAULT '2025-1',
        score      DECIMAL(4,2)      NOT NULL CONSTRAINT chk_grades_score CHECK (score >= 0 AND score <= 10),
        status     VARCHAR(20)       NOT NULL CONSTRAINT df_grades_status DEFAULT 'open'
                   CONSTRAINT chk_grades_status CHECK (status IN ('open', 'locked')),
        updated_at DATETIME2(0)      NOT NULL CONSTRAINT df_grades_updated_at DEFAULT SYSDATETIME(),
        CONSTRAINT uq_grades_student_subject_sem UNIQUE (student_id, subject_id, semester),
        CONSTRAINT fk_grades_students FOREIGN KEY (student_id) REFERENCES dbo.students(id) ON DELETE CASCADE,
        CONSTRAINT fk_grades_subjects FOREIGN KEY (subject_id) REFERENCES dbo.subjects(id) ON DELETE CASCADE
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'idx_grades_semester_status' AND object_id = OBJECT_ID(N'dbo.grades'))
    CREATE INDEX idx_grades_semester_status ON dbo.grades(semester, status);
GO

-- 8. Bảng audit_logs
IF OBJECT_ID(N'dbo.audit_logs', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.audit_logs (
        id         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        table_name VARCHAR(50)       NOT NULL,
        action     VARCHAR(30)       NOT NULL,
        record_id  INT               NULL,
        old_value  NVARCHAR(MAX)     NULL,
        new_value  NVARCHAR(MAX)     NULL,
        changed_by NVARCHAR(100)     NOT NULL CONSTRAINT df_audit_changed_by DEFAULT N'system',
        changed_at DATETIME2(0)      NOT NULL CONSTRAINT df_audit_changed_at DEFAULT SYSDATETIME()
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'idx_audit_logs_table_time' AND object_id = OBJECT_ID(N'dbo.audit_logs'))
    CREATE INDEX idx_audit_logs_table_time ON dbo.audit_logs(table_name, changed_at DESC);
GO


-- ============================================================================
-- 03_InsertData.sql
-- Dữ liệu mẫu (idempotent: chỉ chèn khi bảng còn trống để không mất dữ liệu cũ)
-- Mật khẩu mẫu (bcrypt):
--   Admin  : admin@studyhub.edu.vn   / admin123
--   Teacher: gv.minh@studyhub.edu.vn / teacher123
--            gv.lan@studyhub.edu.vn  / teacher123
--   Student: an@studyhub.edu.vn      / student123
--            binh@studyhub.edu.vn    / student123
--            cuong@studyhub.edu.vn   / student123
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.users)
BEGIN
    SET IDENTITY_INSERT dbo.users ON;
    INSERT INTO dbo.users (id, fullname, email, password, role) VALUES
    (1, N'Quản trị viên Hệ thống', N'admin@studyhub.edu.vn',   N'$2y$10$mEBVpgtoZ4gYT03zEspL.eruBa82ljHYNIcRD6Kk0bAFqN.4PbdcW', 'admin'),
    (2, N'TS. Nguyễn Hoàng Minh',  N'gv.minh@studyhub.edu.vn', N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher'),
    (3, N'ThS. Phạm Thị Lan',      N'gv.lan@studyhub.edu.vn',  N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher'),
    (4, N'Nguyễn Văn An',          N'an@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student'),
    (5, N'Trần Thị Bình',          N'binh@studyhub.edu.vn',    N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student'),
    (6, N'Lê Minh Cường',          N'cuong@studyhub.edu.vn',   N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student');
    SET IDENTITY_INSERT dbo.users OFF;
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.teachers)
BEGIN
    SET IDENTITY_INSERT dbo.teachers ON;
    INSERT INTO dbo.teachers (id, user_id, teacher_code, full_name, email, department) VALUES
    (1, 2, 'GV001', N'TS. Nguyễn Hoàng Minh', N'gv.minh@studyhub.edu.vn', N'Hệ thống thông tin'),
    (2, 3, 'GV002', N'ThS. Phạm Thị Lan',     N'gv.lan@studyhub.edu.vn',  N'Khoa học máy tính');
    SET IDENTITY_INSERT dbo.teachers OFF;
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.classes)
BEGIN
    SET IDENTITY_INSERT dbo.classes ON;
    INSERT INTO dbo.classes (id, class_code, class_name, max_students, current_students, advisor_id) VALUES
    (1, 'CNTT01', N'Công nghệ thông tin 01', 40, 0, 1),
    (2, 'CNTT02', N'Công nghệ thông tin 02', 40, 0, 2),
    (3, 'HTTT01', N'Hệ thống thông tin 01',  35, 0, 1);
    SET IDENTITY_INSERT dbo.classes OFF;
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.students)
BEGIN
    SET IDENTITY_INSERT dbo.students ON;
    INSERT INTO dbo.students (id, user_id, student_code, full_name, email, phone, class_id, class_name, date_of_birth, gender) VALUES
    (1, 4,    'SV001', N'Nguyễn Văn An', N'an@studyhub.edu.vn',    '0901234567', 1, N'CNTT01', '2004-03-15', N'Nam'),
    (2, 5,    'SV002', N'Trần Thị Bình', N'binh@studyhub.edu.vn',  '0912345678', 1, N'CNTT01', '2004-07-22', N'Nữ'),
    (3, 6,    'SV003', N'Lê Minh Cường', N'cuong@studyhub.edu.vn', '0923456789', 2, N'CNTT02', '2003-11-05', N'Nam'),
    (4, NULL, 'SV004', N'Phạm Gia Huy',  N'huy@studyhub.edu.vn',   '0934567890', 2, N'CNTT02', '2004-01-18', N'Nam'),
    (5, NULL, 'SV005', N'Đỗ Thu Trang',  N'trang@studyhub.edu.vn', '0945678901', 3, N'HTTT01', '2004-09-10', N'Nữ');
    SET IDENTITY_INSERT dbo.students OFF;

    UPDATE c
    SET c.current_students = (SELECT COUNT(*) FROM dbo.students s WHERE s.class_id = c.id)
    FROM dbo.classes c;
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.subjects)
BEGIN
    SET IDENTITY_INSERT dbo.subjects ON;
    INSERT INTO dbo.subjects (id, code, name, credits) VALUES
    (1, 'MH01', N'Lập trình PHP MVC',              3),
    (2, 'MH02', N'Hệ quản trị cơ sở dữ liệu',      4),
    (3, 'MH03', N'Mạng máy tính',                  3),
    (4, 'MH04', N'Cấu trúc dữ liệu và giải thuật', 4),
    (5, 'MH05', N'Hệ điều hành',                   3);
    SET IDENTITY_INSERT dbo.subjects OFF;
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.teaching_assignments)
BEGIN
    INSERT INTO dbo.teaching_assignments (teacher_id, subject_id, class_id, semester) VALUES
    (1, 1, 1, '2025-1'),
    (1, 2, 1, '2025-1'),
    (1, 2, 3, '2025-1'),
    (2, 3, 1, '2025-1'),
    (2, 4, 2, '2025-1');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.grades)
BEGIN
    INSERT INTO dbo.grades (student_id, subject_id, semester, score, status) VALUES
    (1, 1, '2025-1', 8.50, 'open'),
    (1, 2, '2025-1', 7.50, 'open'),
    (1, 3, '2025-1', 8.00, 'open'),
    (2, 1, '2025-1', 9.00, 'open'),
    (2, 2, '2025-1', 8.75, 'open'),
    (2, 3, '2025-1', 8.00, 'open'),
    (3, 4, '2025-1', 7.50, 'open'),
    (3, 2, '2025-1', 6.50, 'open'),
    (4, 4, '2025-1', 3.50, 'open'),
    (5, 2, '2025-1', 9.20, 'open');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.audit_logs)
BEGIN
    INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by) VALUES
    ('system', 'INIT', NULL, NULL, N'Khởi tạo CSDL StudyHub_HQTCSDL trên SQL Server 2022 (8 bảng, 28 đối tượng, RBAC)', N'admin@studyhub.edu.vn');
END
GO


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


-- ============================================================================
-- 05_Views.sql
-- 5 Views (TV1 -> TV5) viết bằng T-SQL
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- [TV1 - View 1] Tổng quan sinh viên kèm thông tin lớp, tín chỉ tích lũy và GPA
CREATE OR ALTER VIEW dbo.v_student_overview AS
SELECT
    s.id,
    s.user_id,
    s.student_code,
    s.full_name,
    s.email,
    s.phone,
    s.class_id,
    COALESCE(c.class_code, s.class_name) AS class_code,
    COALESCE(c.class_name, s.class_name) AS class_full_name,
    s.date_of_birth,
    s.gender,
    COUNT(g.id) AS total_subjects,
    ISNULL(SUM(CASE WHEN g.score >= 4.00 THEN sub.credits ELSE 0 END), 0) AS earned_credits,
    dbo.fn_calc_student_gpa(s.id) AS gpa
FROM dbo.students s
LEFT JOIN dbo.classes  c   ON c.id   = s.class_id
LEFT JOIN dbo.grades   g   ON g.student_id = s.id
LEFT JOIN dbo.subjects sub ON sub.id = g.subject_id
GROUP BY
    s.id, s.user_id, s.student_code, s.full_name, s.email, s.phone,
    s.class_id, c.class_code, c.class_name, s.class_name, s.date_of_birth, s.gender;
GO

-- [TV2 - View 2] Thống kê môn học (số SV học, điểm TB, min/max, tỷ lệ qua môn)
CREATE OR ALTER VIEW dbo.v_subject_statistics AS
SELECT
    sub.id,
    sub.code,
    sub.name,
    sub.credits,
    COUNT(g.id) AS student_count,
    CAST(ISNULL(ROUND(AVG(g.score), 2), 0.00) AS DECIMAL(4,2)) AS avg_score,
    ISNULL(MAX(g.score), 0.00) AS max_score,
    ISNULL(MIN(g.score), 0.00) AS min_score,
    dbo.fn_get_subject_pass_rate(sub.id) AS pass_rate
FROM dbo.subjects sub
LEFT JOIN dbo.grades g ON g.subject_id = sub.id
GROUP BY sub.id, sub.code, sub.name, sub.credits;
GO

-- [TV3 - View 3] Bảng điểm chi tiết (SV, lớp, môn, học kỳ, điểm số, điểm chữ, trạng thái)
CREATE OR ALTER VIEW dbo.v_grade_details AS
SELECT
    g.id,
    g.student_id,
    s.user_id AS student_user_id,
    s.student_code,
    s.full_name AS student_name,
    s.class_id,
    COALESCE(c.class_code, s.class_name) AS student_class,
    g.subject_id,
    sub.code AS subject_code,
    sub.name AS subject_name,
    sub.credits,
    g.semester,
    g.score,
    dbo.fn_score_to_letter(g.score) AS letter_grade,
    CASE WHEN g.score >= 4.00 THEN N'Đạt' ELSE N'Trượt' END AS result_label,
    g.status,
    g.updated_at
FROM dbo.grades g
INNER JOIN dbo.students s   ON s.id   = g.student_id
LEFT  JOIN dbo.classes  c   ON c.id   = s.class_id
INNER JOIN dbo.subjects sub ON sub.id = g.subject_id;
GO

-- [TV4 - View 4] Bảng xếp hạng GPA và xếp loại học lực theo sinh viên
CREATE OR ALTER VIEW dbo.v_student_gpa_ranking AS
SELECT
    s.id AS student_id,
    s.student_code,
    s.full_name,
    s.class_id,
    COALESCE(c.class_code, s.class_name) AS class_code,
    COUNT(g.id) AS graded_subjects,
    ISNULL(SUM(CASE WHEN g.score >= 4.00 THEN sub.credits ELSE 0 END), 0) AS earned_credits,
    dbo.fn_calc_student_gpa(s.id) AS gpa,
    CASE
        WHEN COUNT(g.id) = 0 THEN N'Chưa có điểm'
        WHEN dbo.fn_calc_student_gpa(s.id) >= 9.00 THEN N'Xuất sắc'
        WHEN dbo.fn_calc_student_gpa(s.id) >= 8.00 THEN N'Giỏi'
        WHEN dbo.fn_calc_student_gpa(s.id) >= 6.50 THEN N'Khá'
        WHEN dbo.fn_calc_student_gpa(s.id) >= 5.00 THEN N'Trung bình'
        ELSE N'Yếu'
    END AS academic_rank
FROM dbo.students s
LEFT JOIN dbo.classes  c   ON c.id   = s.class_id
LEFT JOIN dbo.grades   g   ON g.student_id = s.id
LEFT JOIN dbo.subjects sub ON sub.id = g.subject_id
GROUP BY s.id, s.student_code, s.full_name, s.class_id, c.class_code, s.class_name;
GO

-- [TV5 - View 5] Nhật ký kiểm toán hệ thống (Audit Logs)
CREATE OR ALTER VIEW dbo.v_audit_log_report AS
SELECT
    a.id,
    a.table_name,
    a.action,
    a.record_id,
    a.old_value,
    a.new_value,
    a.changed_by,
    COALESCE(u.fullname, a.changed_by) AS actor_name,
    COALESCE(u.role, 'system') AS actor_role,
    a.changed_at
FROM dbo.audit_logs a
LEFT JOIN dbo.users u ON u.email = a.changed_by;
GO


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


-- ============================================================================
-- 07_Triggers.sql
-- 7 Triggers xử lý theo tập bản ghi (set-based, hỗ trợ thao tác nhiều dòng)
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- [TV1 - Trigger 1] Tự động tăng sĩ số lớp khi thêm 1 hoặc nhiều sinh viên
CREATE OR ALTER TRIGGER dbo.trg_students_after_insert
ON dbo.students
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted WHERE class_id IS NOT NULL) RETURN;

    UPDATE c
    SET c.current_students = c.current_students + agg.cnt
    FROM dbo.classes c
    INNER JOIN (
        SELECT class_id, COUNT(*) AS cnt
        FROM inserted
        WHERE class_id IS NOT NULL
        GROUP BY class_id
    ) agg ON agg.class_id = c.id;
END;
GO

-- [TV1 - Trigger 2] Tự động đồng bộ sĩ số khi chuyển lớp cho 1 hoặc nhiều sinh viên
CREATE OR ALTER TRIGGER dbo.trg_students_after_update
ON dbo.students
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(class_id) RETURN;

    ;WITH ClassDelta AS (
        SELECT d.class_id, -COUNT(*) AS delta
        FROM deleted d
        INNER JOIN inserted i ON i.id = d.id
        WHERE d.class_id IS NOT NULL
          AND ISNULL(d.class_id, -1) <> ISNULL(i.class_id, -1)
        GROUP BY d.class_id

        UNION ALL

        SELECT i.class_id, COUNT(*) AS delta
        FROM inserted i
        INNER JOIN deleted d ON d.id = i.id
        WHERE i.class_id IS NOT NULL
          AND ISNULL(d.class_id, -1) <> ISNULL(i.class_id, -1)
        GROUP BY i.class_id
    ),
    AggDelta AS (
        SELECT class_id, SUM(delta) AS net_delta
        FROM ClassDelta
        GROUP BY class_id
    )
    UPDATE c
    SET c.current_students = CASE
            WHEN c.current_students + a.net_delta < 0 THEN 0
            ELSE c.current_students + a.net_delta
        END
    FROM dbo.classes c
    INNER JOIN AggDelta a ON a.class_id = c.id;
END;
GO

-- [TV1 - Trigger 3] Tự động giảm sĩ số lớp khi xóa 1 hoặc nhiều sinh viên
CREATE OR ALTER TRIGGER dbo.trg_students_after_delete
ON dbo.students
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM deleted WHERE class_id IS NOT NULL) RETURN;

    UPDATE c
    SET c.current_students = CASE
            WHEN c.current_students - agg.cnt < 0 THEN 0
            ELSE c.current_students - agg.cnt
        END
    FROM dbo.classes c
    INNER JOIN (
        SELECT class_id, COUNT(*) AS cnt
        FROM deleted
        WHERE class_id IS NOT NULL
        GROUP BY class_id
    ) agg ON agg.class_id = c.id;
END;
GO

-- [TV2 - Trigger 4] Chặn xóa môn học nếu môn học đã có bản ghi điểm
CREATE OR ALTER TRIGGER dbo.trg_subjects_before_delete
ON dbo.subjects
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN dbo.grades g ON g.subject_id = d.id
    )
    BEGIN
        THROW 50020, N'Không thể xóa môn học vì đã có sinh viên được ghi nhận điểm!', 1;
    END

    DELETE s
    FROM dbo.subjects s
    INNER JOIN deleted d ON s.id = d.id;
END;
GO

-- [TV3 - Trigger 5] Kiểm tra điểm 0-10 & chặn sửa khi điểm đã bị khóa (status = 'locked')
CREATE OR ALTER TRIGGER dbo.trg_grades_before_update
ON dbo.grades
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted WHERE score < 0 OR score > 10)
        THROW 50021, N'Điểm số không hợp lệ! Vui lòng nhập điểm từ 0 đến 10.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.id = d.id
        WHERE d.status = 'locked' AND i.status = 'locked'
    )
        THROW 50022, N'Bản ghi điểm đã bị khóa (locked), không thể chỉnh sửa!', 1;

    UPDATE g
    SET
        g.student_id = i.student_id,
        g.subject_id = i.subject_id,
        g.semester   = i.semester,
        g.score      = i.score,
        g.status     = i.status,
        g.updated_at = SYSDATETIME()
    FROM dbo.grades g
    INNER JOIN inserted i ON i.id = g.id;
END;
GO

-- [TV4 - Trigger 6] Tự động ghi lịch sử thay đổi điểm vào audit_logs (hỗ trợ nhiều dòng)
CREATE OR ALTER TRIGGER dbo.trg_grades_after_update_log
ON dbo.grades
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_actor NVARCHAR(100) = COALESCE(
        NULLIF(CAST(SESSION_CONTEXT(N'app_current_user') AS NVARCHAR(100)), N''),
        ORIGINAL_LOGIN()
    );

    INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
    SELECT
        'grades',
        'UPDATE_GRADE',
        i.id,
        CONCAT(N'score=', CAST(d.score AS NVARCHAR(10)), N', status=', d.status),
        CONCAT(N'score=', CAST(i.score AS NVARCHAR(10)), N', status=', i.status),
        @v_actor
    FROM inserted i
    INNER JOIN deleted d ON d.id = i.id
    WHERE i.score <> d.score OR i.status <> d.status;
END;
GO

-- [TV5 - Trigger 7] Không cho phép xóa tài khoản Quản trị viên (admin) cuối cùng
CREATE OR ALTER TRIGGER dbo.trg_users_before_delete
ON dbo.users
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM deleted WHERE role = 'admin')
    BEGIN
        DECLARE @v_total_admins  INT;
        DECLARE @v_delete_admins INT;

        SELECT @v_total_admins  = COUNT(*) FROM dbo.users WHERE role = 'admin';
        SELECT @v_delete_admins = COUNT(*) FROM deleted   WHERE role = 'admin';

        IF (@v_total_admins - @v_delete_admins) <= 0
            THROW 50023, N'Không thể xóa tài khoản Quản trị viên (admin) cuối cùng của hệ thống!', 1;
    END

    DELETE u
    FROM dbo.users u
    INNER JOIN deleted d ON u.id = d.id;
END;
GO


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
WITH EXECUTE AS OWNER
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
WITH EXECUTE AS OWNER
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
WITH EXECUTE AS OWNER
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

    IF @p_semester IS NULL OR LTRIM(RTRIM(@p_semester)) = ''
        SET @p_semester = '2025-1';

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
WITH EXECUTE AS OWNER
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

        SELECT @v_affected = COUNT(*)
        FROM dbo.grades WITH (UPDLOCK)
        WHERE semester = @p_semester AND status = 'open';

        IF @v_affected = 0
            THROW 50042, N'Không có bản ghi điểm nào đang mở trong học kỳ này để khóa!', 1;

        UPDATE dbo.grades
        SET status = 'locked', updated_at = SYSDATETIME()
        WHERE semester = @p_semester AND status = 'open';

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
WITH EXECUTE AS OWNER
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

-- Giá trị mặc định chỉ dùng khi mở chạy thủ công trực tiếp trên SSMS (chưa qua setup.bat)
IF LEFT(@p_admin_pass, 2)   = N'__' SET @p_admin_pass   = N'ChangeMe_Admin@2026!';
IF LEFT(@p_teacher_pass, 2) = N'__' SET @p_teacher_pass = N'ChangeMe_Teacher@2026!';
IF LEFT(@p_student_pass, 2) = N'__' SET @p_student_pass = N'ChangeMe_Student@2026!';
IF LEFT(@p_auth_pass, 2)    = N'__' SET @p_auth_pass    = N'ChangeMe_Auth@2026!';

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

ALTER ROLE role_admin   ADD MEMBER user_admin;
ALTER ROLE role_teacher ADD MEMBER user_teacher;
ALTER ROLE role_student ADD MEMBER user_student;
ALTER ROLE role_auth    ADD MEMBER user_auth;
GO

-- ============================================================================
-- 4. PHÂN QUYỀN CHI TIẾT CHO TỪNG ROLE (GRANT / DENY)
-- ============================================================================

-- 4.1. role_admin: Toàn quyền nghiệp vụ trên schema dbo của StudyHub_HQTCSDL
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::dbo TO role_admin;
GO

-- 4.2. role_auth: Chỉ phục vụ xác thực đăng nhập (tối thiểu, cấm mọi lệnh ghi)
GRANT SELECT ON dbo.users    TO role_auth;
GRANT SELECT ON dbo.teachers TO role_auth;
GRANT SELECT ON dbo.students TO role_auth;

DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO role_auth;
DENY SELECT ON dbo.grades     TO role_auth;
DENY SELECT ON dbo.audit_logs TO role_auth;
GO

-- 4.3. role_teacher: Chỉ đọc bảng nghiệp vụ & View; ghi điểm BẮT BUỘC đi qua Stored Procedure
GRANT SELECT ON dbo.students             TO role_teacher;
GRANT SELECT ON dbo.classes              TO role_teacher;
GRANT SELECT ON dbo.subjects             TO role_teacher;
GRANT SELECT ON dbo.teachers             TO role_teacher;
GRANT SELECT ON dbo.teaching_assignments TO role_teacher;
GRANT SELECT ON dbo.grades               TO role_teacher;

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

-- 4.4. role_student: Nguyên tắc quyền tối thiểu (Row-Level Security qua SP)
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


