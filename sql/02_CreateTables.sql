-- ============================================================================
-- 02_CreateTables.sql
-- Thiết kế 10 bảng chuẩn hóa (idempotent: chỉ tạo nếu bảng chưa tồn tại)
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

-- Danh mục học kỳ. Khi nâng cấp, suy ra trạng thái từ các điểm hiện có.
IF OBJECT_ID(N'dbo.semesters', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.semesters (
        id INT IDENTITY PRIMARY KEY,
        semester_code VARCHAR(20) NOT NULL UNIQUE,
        semester_name NVARCHAR(100) NOT NULL,
        start_date DATE NULL,
        end_date DATE NULL,
        status VARCHAR(10) NOT NULL DEFAULT 'open' CHECK (status IN ('open','locked')),
        locked_at DATETIME2 NULL,
        locked_by NVARCHAR(100) NULL,
        CHECK (end_date >= start_date),
        CHECK (LEN(TRIM(semester_code)) > 0)
    );
END;
GO
;WITH codes AS (
    SELECT semester FROM dbo.grades UNION SELECT semester FROM dbo.teaching_assignments
    UNION SELECT '2024-1' UNION SELECT '2024-2' UNION SELECT '2025-1'
)
INSERT dbo.semesters(semester_code, semester_name, status)
SELECT c.semester, CONCAT(N'Học kỳ ', c.semester),
       CASE WHEN EXISTS (SELECT 1 FROM dbo.grades WHERE semester=c.semester AND status='open') THEN 'open'
            WHEN EXISTS (SELECT 1 FROM dbo.grades WHERE semester=c.semester) OR c.semester IN ('2024-1','2024-2')
            THEN 'locked' ELSE 'open' END
FROM codes c WHERE NOT EXISTS (SELECT 1 FROM dbo.semesters WHERE semester_code=c.semester);
GO
IF OBJECT_ID(N'dbo.fk_grades_semester', N'F') IS NULL
    ALTER TABLE dbo.grades ADD CONSTRAINT fk_grades_semester FOREIGN KEY (semester) REFERENCES dbo.semesters(semester_code);
IF OBJECT_ID(N'dbo.fk_ta_semester', N'F') IS NULL
    ALTER TABLE dbo.teaching_assignments ADD CONSTRAINT fk_ta_semester FOREIGN KEY (semester) REFERENCES dbo.semesters(semester_code);
GO

-- Chỉ lưu giá trị băm của mã phiên ngẫu nhiên do ứng dụng cấp sau đăng nhập.
IF OBJECT_ID(N'dbo.app_sessions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.app_sessions (
        token_hash BINARY(32) PRIMARY KEY,
        user_id INT NOT NULL REFERENCES dbo.users(id) ON DELETE CASCADE,
        expires_at DATETIME2 NOT NULL
    );
    CREATE INDEX ix_app_sessions_expiry ON dbo.app_sessions(expires_at);
END;
GO
