-- ============================================================================
-- 02_CreateTables.sql
-- Thiết kế 13 bảng chuẩn hóa (idempotent: chỉ tạo nếu bảng chưa tồn tại)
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
        date_of_birth DATE              NULL,
        gender        NVARCHAR(10)      NULL,
        CONSTRAINT fk_students_users
            FOREIGN KEY (user_id) REFERENCES dbo.users(id) ON DELETE SET NULL,
        CONSTRAINT fk_students_classes
            FOREIGN KEY (class_id) REFERENCES dbo.classes(id) ON DELETE SET NULL
    );
END
GO

-- Cột cũ có thể chứa mã hoặc tên lớp nhập tay. Dừng nếu chưa đối chiếu được với lớp thật.
IF COL_LENGTH(N'dbo.students', N'class_name') IS NOT NULL
BEGIN
    EXEC sys.sp_executesql N'
        IF EXISTS (
            SELECT 1
            FROM dbo.students s WITH (TABLOCKX, HOLDLOCK)
            LEFT JOIN dbo.classes c WITH (HOLDLOCK) ON c.id = s.class_id
            WHERE LEN(LTRIM(RTRIM(s.class_name))) > 0
              AND (c.id IS NULL OR LTRIM(RTRIM(s.class_name)) NOT IN (c.class_code, c.class_name))
        )
            THROW 51009, N''Hãy đối chiếu class_id với dữ liệu lớp cũ trong students trước khi nâng cấp.'', 1;
        ALTER TABLE dbo.students DROP COLUMN class_name;';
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

-- Khóa năm học là năm bắt đầu. Mã hiển thị không thể lệch khỏi năm và kỳ.
IF OBJECT_ID('dbo.academic_years','U') IS NULL
    CREATE TABLE dbo.academic_years (
        id INT PRIMARY KEY CHECK(id BETWEEN 1000 AND 9998),
        year_code AS CONVERT(VARCHAR(9),CONCAT(id,'-',id+1)) PERSISTED UNIQUE,
        start_date DATE NULL,
        end_date DATE NULL,
        CHECK(end_date >= start_date)
    );
GO
IF OBJECT_ID(N'dbo.semesters', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.semesters (
        id INT IDENTITY PRIMARY KEY,
        academic_year_id INT NOT NULL REFERENCES dbo.academic_years(id),
        term_no TINYINT NOT NULL CHECK(term_no BETWEEN 1 AND 3),
        CONSTRAINT uq_year_term UNIQUE(academic_year_id,term_no),
        semester_code AS CONVERT(VARCHAR(20), CONCAT(academic_year_id,'-',term_no)) PERSISTED UNIQUE,
        semester_name NVARCHAR(100) NOT NULL,
        start_date DATE NULL,
        end_date DATE NULL,
        status VARCHAR(10) NOT NULL DEFAULT 'open' CHECK (status IN ('open','locked')),
        locked_at DATETIME2 NULL,
        locked_by NVARCHAR(100) NULL,
        CHECK (end_date >= start_date)
    );
END;
GO

-- Mở kỳ để quản lý điểm không đồng nghĩa với cho phép tự đăng ký.
IF COL_LENGTH('dbo.semesters','registration_open') IS NULL
    ALTER TABLE dbo.semesters ADD registration_open BIT NOT NULL CONSTRAINT df_registration_open DEFAULT 0 WITH VALUES;
GO
IF OBJECT_ID('dbo.ck_registration_open','C') IS NULL
    ALTER TABLE dbo.semesters ADD CONSTRAINT ck_registration_open CHECK(status='open' OR registration_open=0);
GO

-- Các bản cũ chuyển đổi tại 03b, sau khi đã kiểm tra dữ liệu.
IF OBJECT_ID('dbo.teaching_assignments','U') IS NULL AND OBJECT_ID('dbo.course_sections','U') IS NULL
BEGIN
    CREATE TABLE dbo.course_sections (
        id INT IDENTITY PRIMARY KEY,
        section_code VARCHAR(60) NOT NULL UNIQUE,
        subject_id INT NOT NULL REFERENCES dbo.subjects(id),
        semester_id INT NOT NULL REFERENCES dbo.semesters(id),
        capacity INT NOT NULL CHECK(capacity>0)
    );
    CREATE INDEX ix_section_term ON dbo.course_sections(semester_id,subject_id);
    CREATE TABLE dbo.teaching_assignments (
        id INT IDENTITY PRIMARY KEY,
        teacher_id INT NOT NULL REFERENCES dbo.teachers(id) ON DELETE CASCADE,
        section_id INT NOT NULL REFERENCES dbo.course_sections(id),
        CONSTRAINT uq_section_teacher UNIQUE(section_id,teacher_id)
    );
    CREATE TABLE dbo.enrollments (
        id INT IDENTITY PRIMARY KEY,
        section_id INT NOT NULL REFERENCES dbo.course_sections(id),
        student_id INT NOT NULL REFERENCES dbo.students(id),
        CONSTRAINT uq_section_student UNIQUE(section_id,student_id)
    );
    CREATE INDEX ix_enrollment_student ON dbo.enrollments(student_id,section_id);
    CREATE TABLE dbo.grades (
        id         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        enrollment_id INT NOT NULL CONSTRAINT uq_grade_enrollment UNIQUE,
        score      DECIMAL(4,2)      NOT NULL CONSTRAINT chk_grades_score CHECK (score >= 0 AND score <= 10),
        status     VARCHAR(20)       NOT NULL CONSTRAINT df_grades_status DEFAULT 'open'
                   CONSTRAINT chk_grades_status CHECK (status IN ('open', 'locked')),
        updated_at DATETIME2(0)      NOT NULL CONSTRAINT df_grades_updated_at DEFAULT SYSDATETIME(),
        CONSTRAINT fk_grades_enrollment FOREIGN KEY(enrollment_id) REFERENCES dbo.enrollments(id)
    );
END
GO

-- Bảng audit_logs
IF OBJECT_ID(N'dbo.audit_logs', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.audit_logs (
        id         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        table_name VARCHAR(50)       NOT NULL,
        action     VARCHAR(30)       NOT NULL,
        record_id  INT               NULL,
        old_value  NVARCHAR(MAX)     NULL,
        new_value  NVARCHAR(MAX)     NULL,
        user_id    INT NULL CONSTRAINT fk_audit_logs_user REFERENCES dbo.users(id) ON DELETE SET NULL,
        changed_by NVARCHAR(100)     NOT NULL CONSTRAINT df_audit_changed_by DEFAULT N'system',
        changed_at DATETIME2(0)      NOT NULL CONSTRAINT df_audit_changed_at DEFAULT SYSDATETIME()
    );
END
GO

-- Chỉ đối chiếu email một lần khi thêm cột. Không gắn lại nhật ký sau khi xóa tài khoản.
IF COL_LENGTH(N'dbo.audit_logs', N'user_id') IS NULL
BEGIN
    ALTER TABLE dbo.audit_logs ADD user_id INT NULL;
    EXEC sys.sp_executesql N'
        UPDATE a SET user_id=u.id
        FROM dbo.audit_logs a JOIN dbo.users u ON u.email=a.changed_by
        WHERE u.created_at<=a.changed_at AND a.changed_by NOT IN (N''system'',N''studyhub-seed'');';
END;
GO
IF OBJECT_ID(N'dbo.fk_audit_logs_user', N'F') IS NULL
    ALTER TABLE dbo.audit_logs WITH CHECK ADD CONSTRAINT fk_audit_logs_user
        FOREIGN KEY(user_id) REFERENCES dbo.users(id) ON DELETE SET NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name=N'ix_audit_logs_user' AND object_id=OBJECT_ID(N'dbo.audit_logs'))
    CREATE INDEX ix_audit_logs_user ON dbo.audit_logs(user_id,changed_at DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'idx_audit_logs_table_time' AND object_id = OBJECT_ID(N'dbo.audit_logs'))
    CREATE INDEX idx_audit_logs_table_time ON dbo.audit_logs(table_name, changed_at DESC);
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
