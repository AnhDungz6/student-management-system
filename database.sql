-- StudyHub - SQL Server 2022. Cài mới bằng setup.bat, nâng cấp bằng scripts/upgrade_database.ps1.
-- Tổng hợp sql/01 đến sql/09, gồm 03b_Sections.sql. Không chứa mật khẩu cục bộ.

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

-- ============================================================================
-- 03_InsertData.sql
-- Sau khi nạp đủ 9 phần: 159 tài khoản, 12 giảng viên, 12 lớp, 150 sinh viên,
-- 20 môn, 71 phân công, 912 điểm và 52 nhật ký trên CSDL mới.
-- Phần 1–8 là bộ dữ liệu gốc, chỉ chèn khi từng bảng còn trống:
--   - 33 tài khoản (1 Giáo vụ khoa, 6 Giảng viên, 26 Sinh viên)
--   - 6 Giảng viên, 6 Lớp học, 30 Sinh viên (SV001 -> SV030)
--   - 10 Môn học (MH01 -> MH10; riêng MH10 chưa có điểm để demo xóa an toàn)
--   - 29 Phân công giảng dạy qua 3 học kỳ (2024-1, 2024-2, 2025-1)
--   - 142 Bản ghi điểm (2024-1 & 2024-2 đã khóa; 2025-1 đang mở)
--   - 15 Bản ghi nhật ký kiểm toán (Audit Logs)
--
-- Mật khẩu mẫu (bcrypt):
--   Giáo vụ khoa: admin@studyhub.edu.vn                             / admin123
--   Teacher: gv.minh@, gv.lan@, gv.hung@, gv.ha@, gv.thang@, gv.maianh@studyhub.edu.vn / teacher123
--   Student: an@, binh@, cuong@, huy@, trang@, ... (SV001 -> SV026)  / student123
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- 1. Bảng users (33 tài khoản: giữ đúng ID 1..6 tương thích mọi kịch bản kiểm thử)
IF NOT EXISTS (SELECT 1 FROM dbo.users)
BEGIN
    SET IDENTITY_INSERT dbo.users ON;
    INSERT INTO dbo.users (id, fullname, email, password, role, created_at) VALUES
    -- Giáo vụ khoa (giữ 1 tài khoản role='admin' để Trigger chặn xóa tài khoản cuối cùng hoạt động ngay)
    (1,  N'Giáo vụ Khoa CNTT',      N'admin@studyhub.edu.vn',     N'$2y$10$mEBVpgtoZ4gYT03zEspL.eruBa82ljHYNIcRD6Kk0bAFqN.4PbdcW', 'admin',   DATEADD(DAY, -90, SYSDATETIME())),
    -- 2 Giảng viên gốc (ID 2..3)
    (2,  N'TS. Nguyễn Hoàng Minh',  N'gv.minh@studyhub.edu.vn',   N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher', DATEADD(DAY, -85, SYSDATETIME())),
    (3,  N'ThS. Phạm Thị Lan',      N'gv.lan@studyhub.edu.vn',    N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher', DATEADD(DAY, -85, SYSDATETIME())),
    -- 3 Sinh viên gốc (ID 4..6)
    (4,  N'Nguyễn Văn An',          N'an@studyhub.edu.vn',        N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -80, SYSDATETIME())),
    (5,  N'Trần Thị Bình',          N'binh@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -80, SYSDATETIME())),
    (6,  N'Lê Minh Cường',          N'cuong@studyhub.edu.vn',     N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -80, SYSDATETIME())),
    -- 4 Giảng viên bổ sung (ID 7..10)
    (7,  N'TS. Vũ Quang Hùng',      N'gv.hung@studyhub.edu.vn',   N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher', DATEADD(DAY, -78, SYSDATETIME())),
    (8,  N'ThS. Đặng Thu Hà',       N'gv.ha@studyhub.edu.vn',     N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher', DATEADD(DAY, -78, SYSDATETIME())),
    (9,  N'PGS.TS. Hoàng Đức Thắng',N'gv.thang@studyhub.edu.vn',  N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher', DATEADD(DAY, -75, SYSDATETIME())),
    (10, N'ThS. Bùi Thị Mai Anh',   N'gv.maianh@studyhub.edu.vn', N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher', DATEADD(DAY, -75, SYSDATETIME())),
    -- 23 Sinh viên bổ sung có tài khoản đăng nhập (ID 11..33 -> SV004..SV026)
    (11, N'Phạm Gia Huy',           N'huy@studyhub.edu.vn',       N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -70, SYSDATETIME())),
    (12, N'Đỗ Thu Trang',           N'trang@studyhub.edu.vn',     N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -70, SYSDATETIME())),
    (13, N'Hoàng Hải Nam',          N'nam@studyhub.edu.vn',       N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -68, SYSDATETIME())),
    (14, N'Vũ Khánh Linh',          N'linh@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -68, SYSDATETIME())),
    (15, N'Đặng Quốc Khánh',        N'khanh@studyhub.edu.vn',     N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -67, SYSDATETIME())),
    (16, N'Bùi Bảo Ngọc',           N'ngoc@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -67, SYSDATETIME())),
    (17, N'Nguyễn Minh Đức',        N'duc@studyhub.edu.vn',       N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -65, SYSDATETIME())),
    (18, N'Trần Thảo Vy',           N'vy@studyhub.edu.vn',        N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -65, SYSDATETIME())),
    (19, N'Phạm Anh Tuấn',          N'tuan@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -64, SYSDATETIME())),
    (20, N'Lê Phương Thảo',         N'thao@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -64, SYSDATETIME())),
    (21, N'Võ Đăng Khoa',           N'khoa@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -62, SYSDATETIME())),
    (22, N'Ngô Lan Phương',         N'phuong@studyhub.edu.vn',    N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -62, SYSDATETIME())),
    (23, N'Dương Minh Quân',        N'quan@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -60, SYSDATETIME())),
    (24, N'Đinh Mai Chi',           N'chi@studyhub.edu.vn',       N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -60, SYSDATETIME())),
    (25, N'Lý Việt Hoàng',          N'hoang@studyhub.edu.vn',     N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -58, SYSDATETIME())),
    (26, N'Trịnh Hải Yến',          N'yen@studyhub.edu.vn',       N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -58, SYSDATETIME())),
    (27, N'Phan Tiến Đạt',          N'dat@studyhub.edu.vn',       N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -56, SYSDATETIME())),
    (28, N'Hồ Như Quỳnh',           N'quynh@studyhub.edu.vn',     N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -56, SYSDATETIME())),
    (29, N'Tạ Thanh Sơn',           N'son@studyhub.edu.vn',       N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -54, SYSDATETIME())),
    (30, N'Chu Mỹ Hạnh',            N'hanh@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -54, SYSDATETIME())),
    (31, N'Nguyễn Hoàng Long',      N'long@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -52, SYSDATETIME())),
    (32, N'Trần Thanh Tú',          N'tu@studyhub.edu.vn',        N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -52, SYSDATETIME())),
    (33, N'Phạm Văn Đông',          N'dong@studyhub.edu.vn',      N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student', DATEADD(DAY, -50, SYSDATETIME()));
    SET IDENTITY_INSERT dbo.users OFF;
END
GO

-- 2. Bảng teachers (6 giảng viên thuộc 6 bộ môn)
IF NOT EXISTS (SELECT 1 FROM dbo.teachers)
BEGIN
    SET IDENTITY_INSERT dbo.teachers ON;
    INSERT INTO dbo.teachers (id, user_id, teacher_code, full_name, email, department) VALUES
    (1, 2,  'GV001', N'TS. Nguyễn Hoàng Minh',   N'gv.minh@studyhub.edu.vn',   N'Hệ thống thông tin'),
    (2, 3,  'GV002', N'ThS. Phạm Thị Lan',       N'gv.lan@studyhub.edu.vn',    N'Khoa học máy tính'),
    (3, 7,  'GV003', N'TS. Vũ Quang Hùng',       N'gv.hung@studyhub.edu.vn',   N'Kỹ thuật phần mềm'),
    (4, 8,  'GV004', N'ThS. Đặng Thu Hà',        N'gv.ha@studyhub.edu.vn',     N'Mạng máy tính & Truyền thông'),
    (5, 9,  'GV005', N'PGS.TS. Hoàng Đức Thắng', N'gv.thang@studyhub.edu.vn',  N'Trí tuệ nhân tạo'),
    (6, 10, 'GV006', N'ThS. Bùi Thị Mai Anh',    N'gv.maianh@studyhub.edu.vn', N'An toàn thông tin');
    SET IDENTITY_INSERT dbo.teachers OFF;
END
GO

-- 3. Bảng classes (6 lớp chuyên ngành)
IF NOT EXISTS (SELECT 1 FROM dbo.classes)
BEGIN
    SET IDENTITY_INSERT dbo.classes ON;
    INSERT INTO dbo.classes (id, class_code, class_name, max_students, current_students, advisor_id) VALUES
    (1, 'CNTT01', N'Công nghệ thông tin 01', 40, 0, 1),
    (2, 'CNTT02', N'Công nghệ thông tin 02', 40, 0, 2),
    (3, 'HTTT01', N'Hệ thống thông tin 01',  35, 0, 1),
    (4, 'KTPM01', N'Kỹ thuật phần mềm 01',   40, 0, 3),
    (5, 'KHMT01', N'Khoa học máy tính 01',   35, 0, 5),
    (6, 'ATTT01', N'An toàn thông tin 01',   30, 0, 6);
    SET IDENTITY_INSERT dbo.classes OFF;
END
GO

-- 4. Bảng students (30 sinh viên phân bổ đều 6 lớp: 6 + 5 + 5 + 5 + 5 + 4)
IF NOT EXISTS (SELECT 1 FROM dbo.students)
BEGIN
    SET IDENTITY_INSERT dbo.students ON;
    INSERT INTO dbo.students (id, user_id, student_code, full_name, email, phone, class_id, date_of_birth, gender) VALUES
    -- 5 sinh viên gốc (giữ nguyên ID 1..5 và lớp học)
    (1,  4,    'SV001', N'Nguyễn Văn An',         N'an@studyhub.edu.vn',     '0901234567', 1, '2004-03-15', N'Nam'),
    (2,  5,    'SV002', N'Trần Thị Bình',         N'binh@studyhub.edu.vn',   '0912345678', 1, '2004-07-22', N'Nữ'),
    (3,  6,    'SV003', N'Lê Minh Cường',         N'cuong@studyhub.edu.vn',  '0923456789', 2, '2003-11-05', N'Nam'),
    (4,  11,   'SV004', N'Phạm Gia Huy',          N'huy@studyhub.edu.vn',    '0934567890', 2, '2004-01-18', N'Nam'),
    (5,  12,   'SV005', N'Đỗ Thu Trang',          N'trang@studyhub.edu.vn',  '0945678901', 3, '2004-09-10', N'Nữ'),
    -- Lớp CNTT01 (thêm 4 SV -> tổng 6 SV)
    (6,  13,   'SV006', N'Hoàng Hải Nam',         N'nam@studyhub.edu.vn',    '0956789012', 1, '2004-05-11', N'Nam'),
    (7,  14,   'SV007', N'Vũ Khánh Linh',         N'linh@studyhub.edu.vn',   '0967890123', 1, '2004-08-29', N'Nữ'),
    (8,  15,   'SV008', N'Đặng Quốc Khánh',       N'khanh@studyhub.edu.vn',  '0978901234', 1, '2003-12-03', N'Nam'),
    (9,  16,   'SV009', N'Bùi Bảo Ngọc',          N'ngoc@studyhub.edu.vn',   '0989012345', 1, '2004-02-14', N'Nữ'),
    -- Lớp CNTT02 (thêm 3 SV -> tổng 5 SV)
    (10, 17,   'SV010', N'Nguyễn Minh Đức',       N'duc@studyhub.edu.vn',    '0902345678', 2, '2004-04-20', N'Nam'),
    (11, 18,   'SV011', N'Trần Thảo Vy',          N'vy@studyhub.edu.vn',     '0913456789', 2, '2004-10-08', N'Nữ'),
    (12, 19,   'SV012', N'Phạm Anh Tuấn',         N'tuan@studyhub.edu.vn',   '0924567890', 2, '2003-09-25', N'Nam'),
    -- Lớp HTTT01 (thêm 4 SV -> tổng 5 SV)
    (13, 20,   'SV013', N'Lê Phương Thảo',        N'thao@studyhub.edu.vn',   '0935678901', 3, '2004-06-12', N'Nữ'),
    (14, 21,   'SV014', N'Võ Đăng Khoa',          N'khoa@studyhub.edu.vn',   '0946789012', 3, '2004-03-30', N'Nam'),
    (15, 22,   'SV015', N'Ngô Lan Phương',        N'phuong@studyhub.edu.vn', '0957890123', 3, '2004-11-17', N'Nữ'),
    (16, 23,   'SV016', N'Dương Minh Quân',       N'quan@studyhub.edu.vn',   '0968901234', 3, '2003-08-04', N'Nam'),
    -- Lớp KTPM01 (5 SV)
    (17, 24,   'SV017', N'Đinh Mai Chi',          N'chi@studyhub.edu.vn',    '0979012345', 4, '2004-01-27', N'Nữ'),
    (18, 25,   'SV018', N'Lý Việt Hoàng',         N'hoang@studyhub.edu.vn',  '0980123456', 4, '2004-07-09', N'Nam'),
    (19, 26,   'SV019', N'Trịnh Hải Yến',         N'yen@studyhub.edu.vn',    '0903456789', 4, '2004-05-23', N'Nữ'),
    (20, 27,   'SV020', N'Phan Tiến Đạt',         N'dat@studyhub.edu.vn',    '0914567890', 4, '2003-10-14', N'Nam'),
    (21, 28,   'SV021', N'Hồ Như Quỳnh',          N'quynh@studyhub.edu.vn',  '0925678901', 4, '2004-12-01', N'Nữ'),
    -- Lớp KHMT01 (5 SV)
    (22, 29,   'SV022', N'Tạ Thanh Sơn',          N'son@studyhub.edu.vn',    '0936789012', 5, '2004-02-08', N'Nam'),
    (23, 30,   'SV023', N'Chu Mỹ Hạnh',           N'hanh@studyhub.edu.vn',   '0947890123', 5, '2004-06-19', N'Nữ'),
    (24, 31,   'SV024', N'Nguyễn Hoàng Long',     N'long@studyhub.edu.vn',   '0958901234', 5, '2004-04-02', N'Nam'),
    (25, 32,   'SV025', N'Trần Thanh Tú',         N'tu@studyhub.edu.vn',     '0969012345', 5, '2004-08-15', N'Nam'),
    (26, 33,   'SV026', N'Phạm Văn Đông',         N'dong@studyhub.edu.vn',   '0970123456', 5, '2004-09-28', N'Nam'),
    -- Lớp ATTT01 (4 SV chưa cấp tài khoản đăng nhập để demo đa dạng trạng thái)
    (27, NULL, 'SV027', N'Lê Đình Thực',          N'thuc@studyhub.edu.vn',   '0981234567', 6, '2004-11-11', N'Nam'),
    (28, NULL, 'SV028', N'Nguyễn Thị Thanh Tâm',  N'tam@studyhub.edu.vn',    '0904567890', 6, '2004-03-07', N'Nữ'),
    (29, NULL, 'SV029', N'Vũ Trung Kiên',         N'kien@studyhub.edu.vn',   '0915678901', 6, '2003-07-21', N'Nam'),
    (30, NULL, 'SV030', N'Đào Minh Nguyệt',       N'nguyet@studyhub.edu.vn', '0926789012', 6, '2004-10-30', N'Nữ');
    SET IDENTITY_INSERT dbo.students OFF;

    UPDATE c
    SET c.current_students = (SELECT COUNT(*) FROM dbo.students s WHERE s.class_id = c.id)
    FROM dbo.classes c;
END
GO

-- 5. Bảng subjects (10 môn học; riêng MH10 chưa có điểm để tiện demo sp_tx_delete_subject_safe)
IF NOT EXISTS (SELECT 1 FROM dbo.subjects)
BEGIN
    SET IDENTITY_INSERT dbo.subjects ON;
    INSERT INTO dbo.subjects (id, code, name, credits) VALUES
    (1,  'MH01', N'Lập trình PHP MVC',              3),
    (2,  'MH02', N'Hệ quản trị cơ sở dữ liệu',      4),
    (3,  'MH03', N'Mạng máy tính',                  3),
    (4,  'MH04', N'Cấu trúc dữ liệu và giải thuật', 4),
    (5,  'MH05', N'Hệ điều hành',                   3),
    (6,  'MH06', N'Lập trình hướng đối tượng',      3),
    (7,  'MH07', N'Phân tích thiết kế hệ thống',    3),
    (8,  'MH08', N'Trí tuệ nhân tạo',               3),
    (9,  'MH09', N'An toàn bảo mật thông tin',      3),
    (10, 'MH10', N'Phát triển ứng dụng di động',    3);
    SET IDENTITY_INSERT dbo.subjects OFF;
END
GO

-- Dữ liệu nguồn theo lớp hành chính chỉ tồn tại trong lúc nạp mẫu.
CREATE TABLE #seed_assignments (id INT IDENTITY, teacher_id INT,subject_id INT,class_id INT,semester VARCHAR(20) COLLATE DATABASE_DEFAULT);
CREATE TABLE #seed_grades (id INT IDENTITY, student_id INT,subject_id INT,semester VARCHAR(20) COLLATE DATABASE_DEFAULT,score DECIMAL(4,2),status VARCHAR(20),updated_at DATETIME2(0));
-- 6. Bảng teaching_assignments (29 phân công trải đều 6 GV, 6 lớp, 3 học kỳ)
IF NOT EXISTS (SELECT 1 FROM #seed_assignments)
BEGIN
    INSERT INTO #seed_assignments (teacher_id, subject_id, class_id, semester) VALUES
    -- Học kỳ 2024-1 (6 phân công)
    (1, 6,  1, '2024-1'), -- GV Minh  | MH06 | CNTT01
    (3, 6,  2, '2024-1'), -- GV Hùng  | MH06 | CNTT02
    (1, 6,  3, '2024-1'), -- GV Minh  | MH06 | HTTT01
    (3, 6,  4, '2024-1'), -- GV Hùng  | MH06 | KTPM01
    (2, 5,  5, '2024-1'), -- GV Lan   | MH05 | KHMT01
    (4, 5,  6, '2024-1'), -- GV Hà    | MH05 | ATTT01
    -- Học kỳ 2024-2 (9 phân công)
    (1, 7,  1, '2024-2'), -- GV Minh  | MH07 | CNTT01
    (4, 5,  1, '2024-2'), -- GV Hà    | MH05 | CNTT01
    (2, 4,  2, '2024-2'), -- GV Lan   | MH04 | CNTT02
    (4, 3,  2, '2024-2'), -- GV Hà    | MH03 | CNTT02
    (1, 7,  3, '2024-2'), -- GV Minh  | MH07 | HTTT01
    (3, 7,  4, '2024-2'), -- GV Hùng  | MH07 | KTPM01
    (3, 4,  4, '2024-2'), -- GV Hùng  | MH04 | KTPM01
    (5, 4,  5, '2024-2'), -- GV Thắng | MH04 | KHMT01
    (6, 3,  6, '2024-2'), -- GV M.Anh | MH03 | ATTT01
    -- Học kỳ 2025-1 (14 phân công - học kỳ hiện tại đang mở)
    (1, 1,  1, '2025-1'), -- GV Minh  | MH01 | CNTT01
    (1, 2,  1, '2025-1'), -- GV Minh  | MH02 | CNTT01
    (1, 2,  3, '2025-1'), -- GV Minh  | MH02 | HTTT01
    (2, 3,  1, '2025-1'), -- GV Lan   | MH03 | CNTT01
    (2, 4,  2, '2025-1'), -- GV Lan   | MH04 | CNTT02
    (3, 2,  2, '2025-1'), -- GV Hùng  | MH02 | CNTT02
    (3, 1,  4, '2025-1'), -- GV Hùng  | MH01 | KTPM01
    (3, 2,  4, '2025-1'), -- GV Hùng  | MH02 | KTPM01
    (3, 10, 4, '2025-1'), -- GV Hùng  | MH10 | KTPM01 (môn mới mở chưa có điểm)
    (4, 3,  3, '2025-1'), -- GV Hà    | MH03 | HTTT01
    (5, 8,  5, '2025-1'), -- GV Thắng | MH08 | KHMT01
    (5, 2,  5, '2025-1'), -- GV Thắng | MH02 | KHMT01
    (6, 9,  6, '2025-1'), -- GV M.Anh | MH09 | ATTT01
    (6, 2,  6, '2025-1'); -- GV M.Anh | MH02 | ATTT01
END
GO

-- 7. Bảng grades (142 bản ghi điểm: 2024-1 & 2024-2 đã khóa; 2025-1 đang mở)
IF NOT EXISTS (SELECT 1 FROM #seed_grades)
BEGIN
    INSERT INTO #seed_grades (student_id, subject_id, semester, score, status, updated_at) VALUES
    -- ========================================================================
    -- HỌC KỲ 2024-1 (30 bản ghi - Đã chốt sổ 'locked')
    -- ========================================================================
    -- CNTT01 (MH06)
    (1,  6, '2024-1', 7.20, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (2,  6, '2024-1', 8.50, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (6,  6, '2024-1', 7.40, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (7,  6, '2024-1', 8.60, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (8,  6, '2024-1', 5.80, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (9,  6, '2024-1', 7.80, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    -- CNTT02 (MH06)
    (3,  6, '2024-1', 6.80, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (4,  6, '2024-1', 4.50, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (10, 6, '2024-1', 7.10, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (11, 6, '2024-1', 8.30, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (12, 6, '2024-1', 4.80, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    -- HTTT01 (MH06)
    (5,  6, '2024-1', 9.10, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (13, 6, '2024-1', 8.20, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (14, 6, '2024-1', 7.50, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (15, 6, '2024-1', 6.00, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (16, 6, '2024-1', 4.60, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    -- KTPM01 (MH06)
    (17, 6, '2024-1', 9.30, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (18, 6, '2024-1', 7.30, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (19, 6, '2024-1', 8.40, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (20, 6, '2024-1', 5.50, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (21, 6, '2024-1', 7.90, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    -- KHMT01 (MH05)
    (22, 5, '2024-1', 9.00, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (23, 5, '2024-1', 7.30, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (24, 5, '2024-1', 8.50, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (25, 5, '2024-1', 8.10, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (26, 5, '2024-1', 7.70, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    -- ATTT01 (MH05)
    (27, 5, '2024-1', 8.30, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (28, 5, '2024-1', 9.00, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (29, 5, '2024-1', 5.80, 'locked', DATEADD(DAY, -70, SYSDATETIME())),
    (30, 5, '2024-1', 6.20, 'locked', DATEADD(DAY, -70, SYSDATETIME())),

    -- ========================================================================
    -- HỌC KỲ 2024-2 (46 bản ghi - Đã chốt sổ 'locked')
    -- ========================================================================
    -- CNTT01 (MH07 + MH05)
    (1,  7, '2024-2', 7.80, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (1,  5, '2024-2', 7.40, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (2,  7, '2024-2', 8.80, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (2,  5, '2024-2', 8.40, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (6,  7, '2024-2', 7.50, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (6,  5, '2024-2', 6.90, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (7,  7, '2024-2', 8.70, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (7,  5, '2024-2', 8.20, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (8,  7, '2024-2', 6.10, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (8,  5, '2024-2', 3.60, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (9,  7, '2024-2', 7.70, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (9,  5, '2024-2', 7.30, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    -- CNTT02 (MH04 + MH03)
    (3,  4, '2024-2', 7.00, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (3,  3, '2024-2', 7.20, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (4,  4, '2024-2', 3.00, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (4,  3, '2024-2', 4.20, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (10, 4, '2024-2', 7.30, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (10, 3, '2024-2', 7.00, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (11, 4, '2024-2', 8.50, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (11, 3, '2024-2', 8.20, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (12, 4, '2024-2', 3.40, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (12, 3, '2024-2', 4.90, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    -- HTTT01 (MH07)
    (5,  7, '2024-2', 9.25, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (13, 7, '2024-2', 8.40, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (14, 7, '2024-2', 7.60, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (15, 7, '2024-2', 6.20, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (16, 7, '2024-2', 3.80, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    -- KTPM01 (MH07 + MH04)
    (17, 7, '2024-2', 9.40, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (17, 4, '2024-2', 9.20, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (18, 7, '2024-2', 7.40, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (18, 4, '2024-2', 7.10, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (19, 7, '2024-2', 8.60, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (19, 4, '2024-2', 8.30, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (20, 7, '2024-2', 5.80, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (20, 4, '2024-2', 3.70, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (21, 7, '2024-2', 7.80, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (21, 4, '2024-2', 7.40, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    -- KHMT01 (MH04)
    (22, 4, '2024-2', 9.20, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (23, 4, '2024-2', 7.40, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (24, 4, '2024-2', 8.70, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (25, 4, '2024-2', 8.30, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (26, 4, '2024-2', 7.80, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    -- ATTT01 (MH03)
    (27, 3, '2024-2', 8.50, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (28, 3, '2024-2', 9.10, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (29, 3, '2024-2', 6.00, 'locked', DATEADD(DAY, -35, SYSDATETIME())),
    (30, 3, '2024-2', 6.30, 'locked', DATEADD(DAY, -35, SYSDATETIME())),

    -- ========================================================================
    -- HỌC KỲ 2025-1 (66 bản ghi - Học kỳ hiện tại đang mở 'open')
    -- ========================================================================
    -- CNTT01 (MH01, MH02, MH03)
    (1,  1, '2025-1', 8.50, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (1,  2, '2025-1', 7.50, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (1,  3, '2025-1', 8.00, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (2,  1, '2025-1', 9.00, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (2,  2, '2025-1', 8.75, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (2,  3, '2025-1', 8.00, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (6,  1, '2025-1', 7.80, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (6,  2, '2025-1', 7.20, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (6,  3, '2025-1', 7.50, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (7,  1, '2025-1', 8.60, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (7,  2, '2025-1', 8.40, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (7,  3, '2025-1', 8.50, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (8,  1, '2025-1', 6.20, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (8,  2, '2025-1', 5.80, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (8,  3, '2025-1', 6.40, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (9,  1, '2025-1', 7.90, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (9,  2, '2025-1', 7.40, 'open', DATEADD(DAY, -5, SYSDATETIME())),
    (9,  3, '2025-1', 7.60, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    -- CNTT02 (MH04, MH02)
    (3,  4, '2025-1', 7.50, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (3,  2, '2025-1', 6.50, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (4,  4, '2025-1', 3.50, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (4,  2, '2025-1', 3.80, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (10, 4, '2025-1', 7.40, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (10, 2, '2025-1', 7.10, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (11, 4, '2025-1', 8.60, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (11, 2, '2025-1', 8.40, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (12, 4, '2025-1', 4.50, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    (12, 2, '2025-1', 3.90, 'open', DATEADD(DAY, -4, SYSDATETIME())),
    -- HTTT01 (MH02, MH03)
    (5,  2, '2025-1', 9.20, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (5,  3, '2025-1', 9.10, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (13, 2, '2025-1', 8.30, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (13, 3, '2025-1', 8.10, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (14, 2, '2025-1', 7.70, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (14, 3, '2025-1', 7.20, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (15, 2, '2025-1', 6.00, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (15, 3, '2025-1', 6.30, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (16, 2, '2025-1', 4.20, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    (16, 3, '2025-1', 5.00, 'open', DATEADD(DAY, -3, SYSDATETIME())),
    -- KTPM01 (MH01, MH02)
    (17, 1, '2025-1', 9.50, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (17, 2, '2025-1', 9.10, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (18, 1, '2025-1', 7.60, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (18, 2, '2025-1', 7.20, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (19, 1, '2025-1', 8.70, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (19, 2, '2025-1', 8.50, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (20, 1, '2025-1', 6.20, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (20, 2, '2025-1', 5.80, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (21, 1, '2025-1', 8.00, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (21, 2, '2025-1', 7.60, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    -- KHMT01 (MH08, MH02)
    (22, 8, '2025-1', 9.30, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (22, 2, '2025-1', 9.00, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (23, 8, '2025-1', 7.60, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (23, 2, '2025-1', 7.50, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (24, 8, '2025-1', 8.80, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (24, 2, '2025-1', 8.50, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (25, 8, '2025-1', 8.20, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (25, 2, '2025-1', 8.10, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (26, 8, '2025-1', 8.00, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    (26, 2, '2025-1', 7.80, 'open', DATEADD(DAY, -2, SYSDATETIME())),
    -- ATTT01 (MH09, MH02)
    (27, 9, '2025-1', 8.60, 'open', DATEADD(DAY, -1, SYSDATETIME())),
    (27, 2, '2025-1', 8.30, 'open', DATEADD(DAY, -1, SYSDATETIME())),
    (28, 9, '2025-1', 9.30, 'open', DATEADD(DAY, -1, SYSDATETIME())),
    (28, 2, '2025-1', 9.10, 'open', DATEADD(DAY, -1, SYSDATETIME())),
    (29, 9, '2025-1', 6.10, 'open', DATEADD(DAY, -1, SYSDATETIME())),
    (29, 2, '2025-1', 5.70, 'open', DATEADD(DAY, -1, SYSDATETIME())),
    (30, 9, '2025-1', 6.40, 'open', DATEADD(DAY, -1, SYSDATETIME())),
    (30, 2, '2025-1', 6.10, 'open', DATEADD(DAY, -1, SYSDATETIME()));
END
GO

-- 8. Bảng audit_logs (15 bản ghi lịch sử hoạt động đa dạng)
IF NOT EXISTS (SELECT 1 FROM dbo.audit_logs)
BEGIN
    INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, changed_by, changed_at) VALUES
    ('system',               'INIT',             NULL, NULL,                         N'Khởi tạo CSDL StudyHub_HQTCSDL trên SQL Server 2022 (8 bảng, 28 đối tượng, RBAC)',   N'admin@studyhub.edu.vn',   DATEADD(DAY, -90, SYSDATETIME())),
    ('grades',               'LOCK_SEMESTER',    NULL, N'semester=2024-1; status=open', N'semester=2024-1; status=locked; affected=30',                                     N'admin@studyhub.edu.vn',   DATEADD(DAY, -68, SYSDATETIME())),
    ('students',             'REGISTER_STUDENT', 24,   NULL,                         N'code=SV024; class_id=5; email=long@studyhub.edu.vn',                                 N'admin@studyhub.edu.vn',   DATEADD(DAY, -52, SYSDATETIME())),
    ('students',             'REGISTER_STUDENT', 25,   NULL,                         N'code=SV025; class_id=5; email=tu@studyhub.edu.vn',                                   N'admin@studyhub.edu.vn',   DATEADD(DAY, -52, SYSDATETIME())),
    ('students',             'REGISTER_STUDENT', 26,   NULL,                         N'code=SV026; class_id=5; email=dong@studyhub.edu.vn',                                 N'admin@studyhub.edu.vn',   DATEADD(DAY, -50, SYSDATETIME())),
    ('grades',               'LOCK_SEMESTER',    NULL, N'semester=2024-2; status=open', N'semester=2024-2; status=locked; affected=46',                                     N'admin@studyhub.edu.vn',   DATEADD(DAY, -33, SYSDATETIME())),
    ('teaching_assignments', 'ASSIGN_TEACHER',   16,   NULL,                         N'GV001 -> MH01 (CNTT01, HK 2025-1)',                                                  N'admin@studyhub.edu.vn',   DATEADD(DAY, -20, SYSDATETIME())),
    ('teaching_assignments', 'ASSIGN_TEACHER',   24,   NULL,                         N'GV003 -> MH10 (KTPM01, HK 2025-1)',                                                  N'admin@studyhub.edu.vn',   DATEADD(DAY, -18, SYSDATETIME())),
    ('students',             'TRANSFER_CLASS',   14,   N'class_id=1',                N'class_id=3 (HTTT01)',                                                                N'admin@studyhub.edu.vn',   DATEADD(DAY, -12, SYSDATETIME())),
    ('grades',               'BATCH_IMPORT',     1,    NULL,                         N'subject_id=1; semester=2025-1; imported_rows=6 (CNTT01)',                            N'gv.minh@studyhub.edu.vn', DATEADD(DAY, -5,  SYSDATETIME())),
    ('grades',               'BATCH_IMPORT',     2,    NULL,                         N'subject_id=2; semester=2025-1; imported_rows=11 (CNTT01, HTTT01)',                   N'gv.minh@studyhub.edu.vn', DATEADD(DAY, -4,  SYSDATETIME())),
    ('grades',               'BATCH_IMPORT',     4,    NULL,                         N'subject_id=4; semester=2025-1; imported_rows=5 (CNTT02)',                            N'gv.lan@studyhub.edu.vn',  DATEADD(DAY, -4,  SYSDATETIME())),
    ('grades',               'UPDATE',           77,   N'score=8.25; status=open',   N'score=8.50; status=open (SV001 - MH01)',                                             N'gv.minh@studyhub.edu.vn', DATEADD(DAY, -3,  SYSDATETIME())),
    ('grades',               'BATCH_IMPORT',     8,    NULL,                         N'subject_id=8; semester=2025-1; imported_rows=5 (KHMT01)',                            N'gv.thang@studyhub.edu.vn',DATEADD(DAY, -2,  SYSDATETIME())),
    ('users',                'CHANGE_PASSWORD',  4,    NULL,                         N'Sinh viên an@studyhub.edu.vn đã cập nhật mật khẩu cá nhân',                          N'an@studyhub.edu.vn',      DATEADD(HOUR, -6, SYSDATETIME()));
    UPDATE a SET user_id=u.id
    FROM dbo.audit_logs a JOIN dbo.users u ON u.email=a.changed_by
    WHERE u.created_at<=a.changed_at;
END
GO

-- 9. Mở rộng bộ mẫu từ 30 lên 150 sinh viên, áp dụng được cả khi đã có trigger.
-- Nạp một lần, không tạo lại tài khoản đã xóa hoặc thay đổi điểm sau khi demo.
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.audit_logs WITH (UPDLOCK, HOLDLOCK)
               WHERE action = 'SEED_150' AND changed_by = N'studyhub-seed')
    BEGIN
        COMMIT;
        PRINT N'Đã có bộ mẫu 150 sinh viên, giữ nguyên dữ liệu hiện tại.';
        RETURN;
    END;

    -- setup.bat cũng gọi file này trên CSDL cũ. Chỉ mở rộng đúng bộ mẫu gốc.
    IF (SELECT COUNT(*) FROM dbo.students) <> 30
       OR (SELECT COUNT(*) FROM dbo.classes WHERE class_code IN ('CNTT01','CNTT02','HTTT01','KTPM01','KHMT01','ATTT01')) <> 6
       OR (SELECT COUNT(*) FROM #seed_assignments) <> 29
       OR EXISTS (SELECT 1 FROM #seed_grades WHERE semester = '2025-1' AND status = 'locked')
    BEGIN
        COMMIT;
        PRINT N'Bỏ qua phần mở rộng do dữ liệu khác bộ mẫu 30 sinh viên hoặc học kỳ đã khóa.';
        RETURN;
    END;

    DECLARE @now DATETIME2(0) = SYSDATETIME();
    DECLARE @teachers TABLE (
        code VARCHAR(5) PRIMARY KEY, full_name NVARCHAR(100),
        email NVARCHAR(100) UNIQUE, department NVARCHAR(100)
    );
    INSERT @teachers VALUES
        ('GV007', N'TS. Trần Quang Hải', N'gv.hai@studyhub.edu.vn', N'Cơ sở dữ liệu'),
        ('GV008', N'ThS. Nguyễn Ánh Dương', N'gv.duong@studyhub.edu.vn', N'Hệ thống thông tin'),
        ('GV009', N'TS. Lê Xuân Bách', N'gv.bach@studyhub.edu.vn', N'Kỹ thuật phần mềm'),
        ('GV010', N'ThS. Đỗ Thu Hương', N'gv.huong@studyhub.edu.vn', N'Kiểm thử phần mềm'),
        ('GV011', N'TS. Phan Thành Trung', N'gv.trung@studyhub.edu.vn', N'Khoa học dữ liệu'),
        ('GV012', N'ThS. Vũ Ngọc Hạnh', N'gv.hanh@studyhub.edu.vn', N'An toàn thông tin');

    DECLARE @students TABLE (
        n INT PRIMARY KEY, class_code VARCHAR(6), full_name NVARCHAR(100), gender NVARCHAR(10),
        code AS 'SV' + RIGHT('000' + CONVERT(VARCHAR(3), n), 3),
        email AS N'sv' + RIGHT('000' + CONVERT(VARCHAR(3), n), 3) + N'@studyhub.edu.vn'
    );
    INSERT @students (n, class_code, full_name, gender) VALUES
        (31, 'CNTT01', N'Nguyễn Hữu Phúc', N'Nam'),
        (32, 'CNTT01', N'Đỗ Minh Thư', N'Nữ'),
        (33, 'CNTT01', N'Phạm Hải Đăng', N'Nam'),
        (34, 'CNTT01', N'Lê Thùy Dương', N'Nữ'),
        (35, 'CNTT01', N'Trần Nhật Tân', N'Nam'),
        (36, 'CNTT02', N'Vũ Thảo Nguyên', N'Nữ'),
        (37, 'CNTT02', N'Trịnh Hoàng Vũ', N'Nam'),
        (38, 'CNTT02', N'Phan Quỳnh Anh', N'Nữ'),
        (39, 'CNTT02', N'Hồ Quốc Bảo', N'Nam'),
        (40, 'CNTT02', N'Nguyễn Ngọc Ánh', N'Nữ'),
        (41, 'HTTT01', N'Tạ Minh Hiếu', N'Nam'),
        (42, 'HTTT01', N'Nguyễn Như Ý', N'Nữ'),
        (43, 'HTTT01', N'Bùi Trọng Nghĩa', N'Nam'),
        (44, 'HTTT01', N'Đặng Ánh Tuyết', N'Nữ'),
        (45, 'HTTT01', N'Trần Anh Khoa', N'Nam'),
        (46, 'KTPM01', N'Đào Ngọc Hân', N'Nữ'),
        (47, 'KTPM01', N'Lê Hải Long', N'Nam'),
        (48, 'KTPM01', N'Ngô Mai Phương', N'Nữ'),
        (49, 'KTPM01', N'Trần Đức Duy', N'Nam'),
        (50, 'KTPM01', N'Phạm Bảo Châu', N'Nữ'),
        (51, 'KHMT01', N'Võ Thành Công', N'Nam'),
        (52, 'KHMT01', N'Dương Hải My', N'Nữ'),
        (53, 'KHMT01', N'Hà Tiến Dũng', N'Nam'),
        (54, 'KHMT01', N'Đỗ Tú Anh', N'Nữ'),
        (55, 'KHMT01', N'Hoàng Gia Bách', N'Nam'),
        (56, 'ATTT01', N'Nguyễn Thanh Mai', N'Nữ'),
        (57, 'ATTT01', N'Phùng Trung Hiếu', N'Nam'),
        (58, 'ATTT01', N'Đinh Ngọc Diệp', N'Nữ'),
        (59, 'ATTT01', N'Phạm Xuân Trường', N'Nam'),
        (60, 'ATTT01', N'Vũ Minh Châu', N'Nữ'),
        (61, 'CNTT03', N'Lê Đình Phong', N'Nam'),
        (62, 'CNTT03', N'Trần Khánh Huyền', N'Nữ'),
        (63, 'CNTT03', N'Nguyễn Trường Giang', N'Nam'),
        (64, 'CNTT03', N'Vũ Diệu Linh', N'Nữ'),
        (65, 'CNTT03', N'Bùi Duy Khánh', N'Nam'),
        (66, 'CNTT03', N'Phạm Phương Nhi', N'Nữ'),
        (67, 'CNTT03', N'Hoàng Khôi Nguyên', N'Nam'),
        (68, 'CNTT03', N'Đặng Bích Ngọc', N'Nữ'),
        (69, 'CNTT03', N'Trần Ngọc Hải', N'Nam'),
        (70, 'CNTT03', N'Hà Thanh Trúc', N'Nữ'),
        (71, 'CNTT03', N'Chu Việt Anh', N'Nam'),
        (72, 'CNTT03', N'Đỗ Thu Hà', N'Nữ'),
        (73, 'CNTT03', N'Lưu Quốc Huy', N'Nam'),
        (74, 'CNTT03', N'Tô Minh Ngọc', N'Nữ'),
        (75, 'CNTT03', N'Đinh Hải Nam', N'Nam'),
        (76, 'HTTT02', N'Trần Kim Chi', N'Nữ'),
        (77, 'HTTT02', N'Võ Tiến Thành', N'Nam'),
        (78, 'HTTT02', N'Nguyễn Thùy Linh', N'Nữ'),
        (79, 'HTTT02', N'Đào Đức Anh', N'Nam'),
        (80, 'HTTT02', N'Lê Thanh Hằng', N'Nữ'),
        (81, 'HTTT02', N'Ngô Vĩnh Phúc', N'Nam'),
        (82, 'HTTT02', N'Hoàng Thu Hiền', N'Nữ'),
        (83, 'HTTT02', N'Hồ Đăng Quang', N'Nam'),
        (84, 'HTTT02', N'Phan Ngọc Lan', N'Nữ'),
        (85, 'HTTT02', N'Nguyễn Cao Sơn', N'Nam'),
        (86, 'HTTT02', N'Bùi Diễm My', N'Nữ'),
        (87, 'HTTT02', N'Trương Khắc Hưng', N'Nam'),
        (88, 'HTTT02', N'Vũ Phương Uyên', N'Nữ'),
        (89, 'HTTT02', N'Phạm Công Minh', N'Nam'),
        (90, 'HTTT02', N'Hà Ngọc Trâm', N'Nữ'),
        (91, 'KTPM02', N'Đỗ Hồng Quân', N'Nam'),
        (92, 'KTPM02', N'Phạm Trà My', N'Nữ'),
        (93, 'KTPM02', N'Nguyễn Tuấn Kiệt', N'Nam'),
        (94, 'KTPM02', N'Dương Phương Anh', N'Nữ'),
        (95, 'KTPM02', N'Trần Quốc Đạt', N'Nam'),
        (96, 'KTPM02', N'Võ Thanh Hương', N'Nữ'),
        (97, 'KTPM02', N'Tạ Anh Đức', N'Nam'),
        (98, 'KTPM02', N'Bùi Gia Linh', N'Nữ'),
        (99, 'KTPM02', N'Lê Anh Vũ', N'Nam'),
        (100, 'KTPM02', N'Trịnh Mỹ Duyên', N'Nữ'),
        (101, 'KTPM02', N'Nguyễn Huy Hoàng', N'Nam'),
        (102, 'KTPM02', N'Đặng Yến Nhi', N'Nữ'),
        (103, 'KTPM02', N'Mai Tấn Phát', N'Nam'),
        (104, 'KTPM02', N'Đào Khánh An', N'Nữ'),
        (105, 'KTPM02', N'Hồ Đức Tài', N'Nam'),
        (106, 'KHMT02', N'Vũ Ngọc Mai', N'Nữ'),
        (107, 'KHMT02', N'Trần Quang Khải', N'Nam'),
        (108, 'KHMT02', N'Lê Thu Thảo', N'Nữ'),
        (109, 'KHMT02', N'Nguyễn Đức Hòa', N'Nam'),
        (110, 'KHMT02', N'Phan Kim Ngân', N'Nữ'),
        (111, 'KHMT02', N'Đinh Tuấn Tú', N'Nam'),
        (112, 'KHMT02', N'Đỗ Hồng Nhung', N'Nữ'),
        (113, 'KHMT02', N'Bùi Hoài Nam', N'Nam'),
        (114, 'KHMT02', N'Hà Thanh Vân', N'Nữ'),
        (115, 'KHMT02', N'Ngô Việt Dũng', N'Nam'),
        (116, 'KHMT02', N'Trần Bảo Trân', N'Nữ'),
        (117, 'KHMT02', N'Võ Minh Triết', N'Nam'),
        (118, 'KHMT02', N'Hoàng Minh Hạnh', N'Nữ'),
        (119, 'KHMT02', N'Lê Hữu Đạt', N'Nam'),
        (120, 'KHMT02', N'Phạm Hà Vy', N'Nữ'),
        (121, 'ATTT02', N'Nguyễn Duy Quang', N'Nam'),
        (122, 'ATTT02', N'Võ Thị Hồng', N'Nữ'),
        (123, 'ATTT02', N'Đoàn Văn Lâm', N'Nam'),
        (124, 'ATTT02', N'Ngô Quỳnh Như', N'Nữ'),
        (125, 'ATTT02', N'Đỗ Minh Trí', N'Nam'),
        (126, 'ATTT02', N'Bùi Hương Giang', N'Nữ'),
        (127, 'ATTT02', N'Trần Hoàng Long', N'Nam'),
        (128, 'ATTT02', N'Phan Diệu Anh', N'Nữ'),
        (129, 'ATTT02', N'Hồ Anh Tuấn', N'Nam'),
        (130, 'ATTT02', N'Vũ Trúc Linh', N'Nữ'),
        (131, 'ATTT02', N'Lê Trọng Tín', N'Nam'),
        (132, 'ATTT02', N'Nguyễn Thùy Trang', N'Nữ'),
        (133, 'ATTT02', N'Đặng Hữu Thắng', N'Nam'),
        (134, 'ATTT02', N'Dương Hà Anh', N'Nữ'),
        (135, 'ATTT02', N'Lưu Gia Hưng', N'Nam'),
        (136, 'KHDL01', N'Đào Phương Linh', N'Nữ'),
        (137, 'KHDL01', N'Lê Việt Hùng', N'Nam'),
        (138, 'KHDL01', N'Trần Yến Vy', N'Nữ'),
        (139, 'KHDL01', N'Nguyễn Hoàng Nam', N'Nam'),
        (140, 'KHDL01', N'Phạm Hồng Hạnh', N'Nữ'),
        (141, 'KHDL01', N'Vũ Hải Minh', N'Nam'),
        (142, 'KHDL01', N'Tạ Thanh Thảo', N'Nữ'),
        (143, 'KHDL01', N'Đỗ Xuân Bắc', N'Nam'),
        (144, 'KHDL01', N'Trương Khánh Ly', N'Nữ'),
        (145, 'KHDL01', N'Bùi Nhật Quang', N'Nam'),
        (146, 'KHDL01', N'Ngô Hải Yến', N'Nữ'),
        (147, 'KHDL01', N'Phan Minh Tú', N'Nam'),
        (148, 'KHDL01', N'Đặng Thùy Chi', N'Nữ'),
        (149, 'KHDL01', N'Nguyễn Bảo Long', N'Nam'),
        (150, 'KHDL01', N'Hoàng Bích Phương', N'Nữ');

    -- Tách tài khoản mẫu khỏi tài khoản sẵn có. Trùng mã hoặc email sẽ hủy cả đợt nạp.
    IF EXISTS (SELECT 1 FROM @students i JOIN dbo.students s ON s.email = i.email OR s.student_code = i.code)
        THROW 51001, N'Mã hoặc email sinh viên đã được sử dụng. Không ghi đè hồ sơ.', 1;

    INSERT dbo.users (fullname, email, password, role, created_at)
    SELECT full_name, email, N'$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy',
           'teacher', DATEADD(DAY, -85, @now) FROM @teachers
    UNION ALL
    SELECT full_name, email, N'$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm',
           'student', DATEADD(DAY, -80 + n % 7, @now) FROM @students;

    INSERT dbo.teachers (user_id, teacher_code, full_name, email, department)
    SELECT u.id, t.code, t.full_name, t.email, t.department
    FROM @teachers t JOIN dbo.users u ON u.email = t.email;

    INSERT dbo.classes (class_code, class_name, max_students, advisor_id)
    SELECT c.code, c.name, c.capacity, t.id
    FROM (VALUES
        ('CNTT03', N'Công nghệ thông tin 03', 40, 'GV007'),
        ('HTTT02', N'Hệ thống thông tin 02', 35, 'GV008'),
        ('KTPM02', N'Kỹ thuật phần mềm 02', 40, 'GV009'),
        ('KHMT02', N'Khoa học máy tính 02', 35, 'GV010'),
        ('ATTT02', N'An toàn thông tin 02', 30, 'GV012'),
        ('KHDL01', N'Khoa học dữ liệu 01', 30, 'GV011')
    ) c(code, name, capacity, advisor) JOIN dbo.teachers t ON t.teacher_code = c.advisor;

    IF EXISTS (
        SELECT 1 FROM (SELECT class_code, COUNT(*) AS added FROM @students GROUP BY class_code) i
        LEFT JOIN dbo.classes c WITH (UPDLOCK, HOLDLOCK) ON c.class_code = i.class_code
        WHERE c.id IS NULL OR c.current_students + i.added > c.max_students
    )
        THROW 51002, N'Thiếu lớp mẫu hoặc lớp đã hết chỗ. Kiểm tra bộ dữ liệu gốc.', 1;

    INSERT dbo.students (user_id, student_code, full_name, email, phone, class_id, date_of_birth, gender)
    SELECT u.id, i.code, i.full_name, i.email,
           '09' + RIGHT('00000000' + CONVERT(VARCHAR(8), 10000000 + i.n * 172391), 8),
           c.id, DATEADD(DAY, (i.n * 137) % 731, CONVERT(DATE,'20030101')), i.gender
    FROM @students i JOIN dbo.users u ON u.email = i.email
    JOIN dbo.classes c ON c.class_code = i.class_code;

    -- Lần cài mới chạy 03 trước 07. Trên máy đã có trigger, không cộng sĩ số lần hai.
    UPDATE c SET current_students = x.actual
    FROM dbo.classes c
    CROSS APPLY (SELECT COUNT(*) AS actual FROM dbo.students s WHERE s.class_id = c.id) x
    WHERE c.current_students <> x.actual AND EXISTS (SELECT 1 FROM @students i WHERE i.class_code = c.class_code);

    INSERT dbo.subjects (code, name, credits) VALUES
        ('MH11', N'Cơ sở dữ liệu', 3),
        ('MH12', N'Xác suất thống kê', 3),
        ('MH13', N'Phát triển ứng dụng web', 3),
        ('MH14', N'Quản trị dữ liệu', 3),
        ('MH15', N'Kiểm thử phần mềm', 3),
        ('MH16', N'Hệ thống thông tin quản lý', 3),
        ('MH17', N'Khai phá dữ liệu', 3),
        ('MH18', N'Kiến trúc phần mềm', 3),
        ('MH19', N'Học máy', 4),
        ('MH20', N'An toàn mạng', 3);

    INSERT #seed_assignments (teacher_id, subject_id, class_id, semester)
    SELECT t.id, m.id, c.id, a.semester
    FROM (VALUES
        ('CNTT03', '2024-1', 'MH06', 'GV003'),
        ('CNTT03', '2024-1', 'MH11', 'GV007'),
        ('CNTT03', '2024-2', 'MH04', 'GV002'),
        ('CNTT03', '2024-2', 'MH12', 'GV008'),
        ('CNTT03', '2025-1', 'MH02', 'GV007'),
        ('CNTT03', '2025-1', 'MH13', 'GV009'),
        ('CNTT03', '2025-1', 'MH15', 'GV010'),
        ('HTTT02', '2024-1', 'MH06', 'GV001'),
        ('HTTT02', '2024-1', 'MH11', 'GV007'),
        ('HTTT02', '2024-2', 'MH07', 'GV001'),
        ('HTTT02', '2024-2', 'MH14', 'GV007'),
        ('HTTT02', '2025-1', 'MH02', 'GV001'),
        ('HTTT02', '2025-1', 'MH16', 'GV008'),
        ('HTTT02', '2025-1', 'MH17', 'GV011'),
        ('KTPM02', '2024-1', 'MH06', 'GV003'),
        ('KTPM02', '2024-1', 'MH11', 'GV007'),
        ('KTPM02', '2024-2', 'MH04', 'GV003'),
        ('KTPM02', '2024-2', 'MH13', 'GV009'),
        ('KTPM02', '2025-1', 'MH01', 'GV003'),
        ('KTPM02', '2025-1', 'MH15', 'GV010'),
        ('KTPM02', '2025-1', 'MH18', 'GV009'),
        ('KHMT02', '2024-1', 'MH06', 'GV003'),
        ('KHMT02', '2024-1', 'MH11', 'GV007'),
        ('KHMT02', '2024-2', 'MH04', 'GV005'),
        ('KHMT02', '2024-2', 'MH12', 'GV008'),
        ('KHMT02', '2025-1', 'MH08', 'GV005'),
        ('KHMT02', '2025-1', 'MH17', 'GV011'),
        ('KHMT02', '2025-1', 'MH19', 'GV011'),
        ('ATTT02', '2024-1', 'MH05', 'GV004'),
        ('ATTT02', '2024-1', 'MH11', 'GV007'),
        ('ATTT02', '2024-2', 'MH03', 'GV004'),
        ('ATTT02', '2024-2', 'MH12', 'GV008'),
        ('ATTT02', '2025-1', 'MH09', 'GV006'),
        ('ATTT02', '2025-1', 'MH14', 'GV008'),
        ('ATTT02', '2025-1', 'MH20', 'GV012'),
        ('KHDL01', '2024-1', 'MH06', 'GV003'),
        ('KHDL01', '2024-1', 'MH11', 'GV007'),
        ('KHDL01', '2024-2', 'MH12', 'GV008'),
        ('KHDL01', '2024-2', 'MH14', 'GV008'),
        ('KHDL01', '2025-1', 'MH08', 'GV005'),
        ('KHDL01', '2025-1', 'MH17', 'GV011'),
        ('KHDL01', '2025-1', 'MH19', 'GV011')
    ) a(class_code, semester, subject_code, teacher_code)
    JOIN dbo.classes c ON c.class_code = a.class_code
    JOIN dbo.subjects m ON m.code = a.subject_code
    JOIN dbo.teachers t ON t.teacher_code = a.teacher_code;
    IF @@ROWCOUNT <> 42 THROW 51003, N'Chưa đủ giảng viên, lớp hoặc môn cho 42 phân công mẫu.', 1;

    -- Chỉ tạo điểm cho sinh viên vừa thêm, theo đúng lớp, môn và học kỳ được phân công.
    -- Giữ MH10 trống để minh họa xóa môn. Các kỳ cũ là dữ liệu lịch sử đã khóa.
    ;WITH courses AS (
        SELECT DISTINCT a.class_id, a.subject_id, a.semester, m.code
        FROM #seed_assignments a JOIN dbo.subjects m ON m.id = a.subject_id
        WHERE a.semester IN ('2024-1','2024-2','2025-1') AND m.code <> 'MH10'
    )
    INSERT #seed_grades (student_id, subject_id, semester, score, status, updated_at)
    SELECT s.id, a.subject_id, a.semester,
           CASE WHEN points > 100 THEN 10.0 ELSE points / 10.0 END,
           CASE WHEN a.semester = '2025-1' THEN 'open' ELSE 'locked' END,
           DATEADD(DAY, CASE a.semester WHEN '2024-1' THEN -70 WHEN '2024-2' THEN -35 ELSE -2 END - i.n % 4, @now)
    FROM @students i JOIN dbo.students s ON s.student_code = i.code
    JOIN courses a ON a.class_id = s.class_id
    -- Năng lực nền theo sinh viên, cộng dao động theo môn. Kết quả giống nhau khi cài lại.
    CROSS APPLY (VALUES (
        CASE WHEN i.n % 13 = 0 THEN 36
             WHEN i.n % 11 = 0 THEN 94
             ELSE 51 + (i.n * 23) % 39 END
        + ABS(CONVERT(BIGINT, CHECKSUM(i.n, a.code, a.semester))) % 27 - 13
    )) v(points);

    -- Nhật ký ghi rõ đây là các đợt nạp dữ liệu mẫu, không gán cho người dùng thật.
    INSERT dbo.audit_logs (table_name, action, new_value, changed_by, changed_at)
    SELECT 'grades', 'SEED_GRADES',
           CONCAT(N'Lớp ', i.class_code, N' • Học kỳ ', g.semester, N' • ', COUNT(*), N' điểm mẫu'),
           N'studyhub-seed', @now
    FROM @students i JOIN dbo.students s ON s.student_code = i.code
    JOIN #seed_grades g ON g.student_id = s.id
    GROUP BY i.class_code, g.semester;

    INSERT dbo.audit_logs (table_name, action, new_value, changed_by, changed_at)
    VALUES ('system','SEED_150',N'Đã thêm 120 sinh viên, 6 giảng viên, 6 lớp, 10 môn và 42 phân công.',N'studyhub-seed',@now);
    IF EXISTS (SELECT 1 FROM dbo.course_sections) OR EXISTS (SELECT 1 FROM dbo.semesters)
        THROW 51004, N'Chỉ nạp mẫu trên cơ sở dữ liệu mới.', 1;
    INSERT dbo.academic_years(id) VALUES (2024),(2025);
    INSERT dbo.semesters(academic_year_id,term_no,semester_name,status)
    VALUES (2024,1,N'Học kỳ 1 năm học 2024-2025','locked'),
           (2024,2,N'Học kỳ 2 năm học 2024-2025','locked'),
           (2025,1,N'Học kỳ 1 năm học 2025-2026','open');

    SELECT DISTINCT subject_id,semester,class_id INTO #groups FROM #seed_assignments
    UNION SELECT g.subject_id,g.semester,s.class_id FROM #seed_grades g JOIN dbo.students s ON s.id=g.student_id;

    INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity)
    SELECT CONCAT('HP',x.subject_id,'-',x.semester,'-',x.class_id),x.subject_id,k.id,c.max_students
    FROM #groups x JOIN dbo.classes c ON c.id=x.class_id JOIN dbo.semesters k ON k.semester_code=x.semester;

    INSERT dbo.teaching_assignments(teacher_id,section_id)
    SELECT a.teacher_id,h.id FROM #seed_assignments a
    JOIN dbo.course_sections h ON h.section_code=CONCAT('HP',a.subject_id,'-',a.semester,'-',a.class_id)
    ORDER BY a.id;

    INSERT dbo.enrollments(section_id,student_id)
    SELECT h.id,s.id FROM #groups x JOIN dbo.students s ON s.class_id=x.class_id
    JOIN dbo.course_sections h ON h.section_code=CONCAT('HP',x.subject_id,'-',x.semester,'-',x.class_id)
    WHERE EXISTS (SELECT 1 FROM dbo.teaching_assignments a WHERE a.section_id=h.id)
       OR EXISTS (SELECT 1 FROM #seed_grades g WHERE g.student_id=s.id AND g.subject_id=x.subject_id AND g.semester=x.semester);
    INSERT dbo.grades(enrollment_id,score,status,updated_at)
    SELECT e.id,g.score,g.status,g.updated_at
    FROM #seed_grades g JOIN dbo.enrollments e ON e.student_id=g.student_id
    JOIN dbo.course_sections h ON h.id=e.section_id AND h.subject_id=g.subject_id
    JOIN dbo.semesters k ON k.id=h.semester_id AND k.semester_code=g.semester
    ORDER BY g.id;
    IF @@ROWCOUNT<>(SELECT COUNT(*) FROM #seed_grades) THROW 51005,N'Thiếu điểm mẫu.',1;
    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
GO
DROP TABLE IF EXISTS #groups, #seed_grades, #seed_assignments;
GO

USE StudyHub_HQTCSDL;
GO
-- Nâng cấp một lần. Dùng lệnh theo từng giai đoạn vì sau khi nâng cấp các cột cũ không còn.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF COL_LENGTH('dbo.grades','enrollment_id') IS NULL
BEGIN
    IF OBJECT_ID('dbo.course_sections','U') IS NULL
    BEGIN
    EXEC sys.sp_executesql N'CREATE TABLE dbo.course_sections (
        id INT IDENTITY PRIMARY KEY,
        section_code VARCHAR(60) NOT NULL UNIQUE,
        subject_id INT NOT NULL REFERENCES dbo.subjects(id),
        semester VARCHAR(20) NOT NULL REFERENCES dbo.semesters(semester_code),
        capacity INT NOT NULL CHECK(capacity>0),
        source_class_id INT NULL, -- dấu vết chuyển đổi, không cấp quyền
        UNIQUE(id, subject_id, semester)
    );
    CREATE TABLE dbo.enrollments (
        section_id INT NOT NULL,
        student_id INT NOT NULL REFERENCES dbo.students(id),
        subject_id INT NOT NULL,
        semester VARCHAR(20) NOT NULL,
        PRIMARY KEY(section_id,student_id),
        CONSTRAINT uq_enrollment UNIQUE(student_id,subject_id,semester),
        FOREIGN KEY(section_id,subject_id,semester) REFERENCES dbo.course_sections(id,subject_id,semester)
    );
    ALTER TABLE dbo.teaching_assignments DROP CONSTRAINT fk_ta_class, uq_teaching_assignment;
    ALTER TABLE dbo.teaching_assignments ALTER COLUMN class_id INT NULL;
    ALTER TABLE dbo.teaching_assignments ADD section_id INT NULL;';
    EXEC sys.sp_executesql N';WITH legacy AS (
        SELECT subject_id,semester,class_id FROM dbo.teaching_assignments
        UNION
        SELECT g.subject_id,g.semester,s.class_id FROM dbo.grades g JOIN dbo.students s ON s.id=g.student_id
    )
    INSERT dbo.course_sections(section_code,subject_id,semester,capacity,source_class_id)
    SELECT CONCAT(''HP'',x.subject_id,''-'',x.semester,''-'',COALESCE(x.class_id,0)),x.subject_id,x.semester,
           (SELECT MAX(n) FROM (VALUES (ISNULL(c.max_students,40)),(cnt.n)) v(n)),x.class_id
    FROM legacy x LEFT JOIN dbo.classes c ON c.id=x.class_id
    CROSS APPLY (SELECT COUNT(*) n FROM dbo.students WHERE ISNULL(class_id,0)=ISNULL(x.class_id,0)) cnt;

    UPDATE a SET section_id=h.id FROM dbo.teaching_assignments a
    JOIN dbo.course_sections h ON h.source_class_id=a.class_id AND h.subject_id=a.subject_id AND h.semester=a.semester;
    ALTER TABLE dbo.teaching_assignments ALTER COLUMN section_id INT NOT NULL;
    ALTER TABLE dbo.teaching_assignments ADD CONSTRAINT uq_section_teacher UNIQUE(section_id,teacher_id),
        CONSTRAINT fk_ta_section FOREIGN KEY(section_id,subject_id,semester)
        REFERENCES dbo.course_sections(id,subject_id,semester);

    INSERT dbo.enrollments(section_id,student_id,subject_id,semester)
    SELECT h.id,s.id,h.subject_id,h.semester
    FROM dbo.course_sections h JOIN dbo.students s ON ISNULL(s.class_id,0)=ISNULL(h.source_class_id,0)
    WHERE EXISTS (SELECT 1 FROM dbo.teaching_assignments a WHERE a.section_id=h.id)
       OR EXISTS (SELECT 1 FROM dbo.grades g WHERE g.student_id=s.id AND g.subject_id=h.subject_id AND g.semester=h.semester);

    -- Khóa tự nhiên: mỗi sinh viên chỉ học một lớp của cùng môn trong một kỳ.
    ALTER TABLE dbo.grades WITH CHECK ADD CONSTRAINT fk_grades_enrollment
        FOREIGN KEY(student_id,subject_id,semester) REFERENCES dbo.enrollments(student_id,subject_id,semester);';
    END;

    IF EXISTS (SELECT 1 FROM dbo.semesters WHERE semester_code NOT LIKE '[1-9][0-9][0-9][0-9]-[123]'
               OR LEFT(semester_code,4)='9999')
        THROW 51006, N'Cần đối chiếu mã kỳ cũ với năm học và kỳ 1, 2 hoặc 3 trước khi nâng cấp.',1;

    -- Khóa ghi trong lúc đối chiếu. Giữ nguyên mã lớp, mã phân công, mã điểm và thời điểm cập nhật.
    DROP TRIGGER IF EXISTS dbo.trg_grades_before_update, dbo.trg_grades_after_update_log,
        dbo.trg_grades_guard_semester, dbo.trg_course_sections_guard_semester, dbo.trg_teaching_assignments_guard_semester;
    ALTER TABLE dbo.semesters ADD academic_year_id INT NULL, term_no TINYINT NULL;
    ALTER TABLE dbo.course_sections ADD semester_id INT NULL;
    ALTER TABLE dbo.enrollments ADD id INT IDENTITY;
    ALTER TABLE dbo.grades ADD enrollment_id INT NULL;
    EXEC sys.sp_executesql N'INSERT dbo.academic_years(id)
    SELECT DISTINCT CONVERT(INT,LEFT(semester_code,4)) FROM dbo.semesters;
    UPDATE dbo.semesters SET academic_year_id=CONVERT(INT,LEFT(semester_code,4)),term_no=CONVERT(TINYINT,RIGHT(semester_code,1));
    UPDATE h SET semester_id=k.id FROM dbo.course_sections h JOIN dbo.semesters k ON k.semester_code=h.semester;
    UPDATE g SET enrollment_id=e.id FROM dbo.grades g JOIN dbo.enrollments e
       ON e.student_id=g.student_id AND e.subject_id=g.subject_id AND e.semester=g.semester;
    IF EXISTS(SELECT 1 FROM dbo.grades WHERE enrollment_id IS NULL)
        THROW 51007,N''Không tìm thấy lượt học tương ứng với điểm cũ.'',1;';

    -- Chỉ gỡ những khóa của lược đồ cũ. Một số do SQL Server tự đặt tên.
    DECLARE @ddl NVARCHAR(MAX)=N'';
    SELECT @ddl+=N'ALTER TABLE dbo.'+QUOTENAME(OBJECT_NAME(parent_object_id))+N' DROP CONSTRAINT '+QUOTENAME(name)+N';'
    FROM sys.foreign_keys WHERE
        (parent_object_id=OBJECT_ID('dbo.enrollments') AND referenced_object_id=OBJECT_ID('dbo.course_sections'))
        OR (parent_object_id=OBJECT_ID('dbo.course_sections') AND referenced_object_id=OBJECT_ID('dbo.semesters'))
        OR (parent_object_id=OBJECT_ID('dbo.teaching_assignments') AND referenced_object_id<>OBJECT_ID('dbo.teachers'))
        OR parent_object_id=OBJECT_ID('dbo.grades');
    EXEC sys.sp_executesql @ddl;
    SET @ddl=N'';
    SELECT @ddl+=N'ALTER TABLE dbo.'+QUOTENAME(OBJECT_NAME(c.parent_object_id))+N' DROP CONSTRAINT '+QUOTENAME(c.name)+N';'
    FROM sys.key_constraints c
    WHERE (c.parent_object_id=OBJECT_ID('dbo.enrollments') AND c.type='PK')
       OR (c.parent_object_id=OBJECT_ID('dbo.course_sections') AND c.type='UQ' AND INDEX_COL('dbo.course_sections',c.unique_index_id,3)='semester')
       OR (c.parent_object_id=OBJECT_ID('dbo.semesters') AND c.type='UQ' AND INDEX_COL('dbo.semesters',c.unique_index_id,1)='semester_code');
    SELECT @ddl+=N'ALTER TABLE dbo.semesters DROP CONSTRAINT '+QUOTENAME(name)+N';'
    FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID('dbo.semesters') AND definition LIKE '%semester_code%';
    EXEC sys.sp_executesql @ddl;
    DROP INDEX IF EXISTS idx_grades_semester_status ON dbo.grades;
    ALTER TABLE dbo.grades DROP CONSTRAINT uq_grades_student_subject_sem,df_grades_semester;
    ALTER TABLE dbo.teaching_assignments DROP CONSTRAINT df_ta_semester;
    ALTER TABLE dbo.enrollments DROP CONSTRAINT uq_enrollment;
    EXEC sys.sp_executesql N'ALTER TABLE dbo.grades DROP COLUMN student_id,subject_id,semester;
    ALTER TABLE dbo.teaching_assignments DROP COLUMN class_id,subject_id,semester;
    ALTER TABLE dbo.enrollments DROP COLUMN subject_id,semester;
    ALTER TABLE dbo.course_sections DROP COLUMN semester,source_class_id;
    ALTER TABLE dbo.semesters DROP COLUMN semester_code;
    ALTER TABLE dbo.semesters ALTER COLUMN academic_year_id INT NOT NULL;
    ALTER TABLE dbo.semesters ALTER COLUMN term_no TINYINT NOT NULL;
    ALTER TABLE dbo.semesters ADD FOREIGN KEY(academic_year_id) REFERENCES dbo.academic_years(id),
        CONSTRAINT uq_year_term UNIQUE(academic_year_id,term_no),CHECK(term_no BETWEEN 1 AND 3);
    ALTER TABLE dbo.semesters ADD semester_code AS CONVERT(VARCHAR(20),CONCAT(academic_year_id,''-'',term_no)) PERSISTED UNIQUE;
    ALTER TABLE dbo.course_sections ALTER COLUMN semester_id INT NOT NULL;
    ALTER TABLE dbo.course_sections ADD FOREIGN KEY(semester_id) REFERENCES dbo.semesters(id);
    CREATE INDEX ix_section_term ON dbo.course_sections(semester_id,subject_id);
    ALTER TABLE dbo.teaching_assignments ADD FOREIGN KEY(section_id) REFERENCES dbo.course_sections(id);
    ALTER TABLE dbo.enrollments ADD PRIMARY KEY(id),CONSTRAINT uq_section_student UNIQUE(section_id,student_id),
        FOREIGN KEY(section_id) REFERENCES dbo.course_sections(id);
    CREATE INDEX ix_enrollment_student ON dbo.enrollments(student_id,section_id);
    ALTER TABLE dbo.grades ALTER COLUMN enrollment_id INT NOT NULL;
    ALTER TABLE dbo.grades ADD CONSTRAINT uq_grade_enrollment UNIQUE(enrollment_id),
        CONSTRAINT fk_grades_enrollment FOREIGN KEY(enrollment_id) REFERENCES dbo.enrollments(id);';
END;
UPDATE dbo.users
SET fullname = N'Giáo vụ Khoa CNTT'
WHERE id = 1 AND role = 'admin' AND fullname = N'Quản trị viên Hệ thống';
COMMIT;
GO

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
    c.class_code,
    c.class_name AS class_full_name,
    s.date_of_birth,
    s.gender,
    COUNT(g.id) AS total_subjects,
    ISNULL(SUM(CASE WHEN g.score >= 4.00 THEN sub.credits ELSE 0 END), 0) AS earned_credits,
    dbo.fn_calc_student_gpa(s.id) AS gpa
FROM dbo.v_visible_students s
LEFT JOIN dbo.classes  c   ON c.id   = s.class_id
LEFT JOIN dbo.v_visible_grades   g   ON g.student_id = s.id
LEFT JOIN dbo.subjects sub ON sub.id = g.subject_id
GROUP BY
    s.id, s.user_id, s.student_code, s.full_name, s.email, s.phone,
    s.class_id, c.class_code, c.class_name, s.date_of_birth, s.gender;
GO

-- [TV2 - View 2] Thống kê môn học (số SV học, điểm TB, min/max, tỷ lệ qua môn)
CREATE OR ALTER VIEW dbo.v_subject_statistics AS
SELECT
    sub.id,
    sub.code,
    sub.name,
    sub.credits,
    COUNT(DISTINCT g.student_id) AS student_count,
    COUNT(g.id) AS grade_count,
    CAST(ISNULL(ROUND(AVG(g.score), 2), 0.00) AS DECIMAL(4,2)) AS avg_score,
    ISNULL(MAX(g.score), 0.00) AS max_score,
    ISNULL(MIN(g.score), 0.00) AS min_score,
    dbo.fn_get_subject_pass_rate(sub.id) AS pass_rate
FROM dbo.subjects sub
LEFT JOIN dbo.v_visible_grades g ON g.subject_id = sub.id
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
    g.section_id, g.section_code, s.class_id,
    g.section_code AS student_class, c.class_code AS administrative_class,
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
FROM dbo.v_visible_grades g
INNER JOIN dbo.v_visible_students s   ON s.id   = g.student_id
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
    c.class_code,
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
FROM dbo.v_visible_students s
LEFT JOIN dbo.classes  c   ON c.id   = s.class_id
LEFT JOIN dbo.v_visible_grades   g   ON g.student_id = s.id
LEFT JOIN dbo.subjects sub ON sub.id = g.subject_id
GROUP BY s.id, s.student_code, s.full_name, s.class_id, c.class_code;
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
    a.user_id, a.changed_by,
    COALESCE(u.fullname, a.changed_by) AS actor_name,
    COALESCE(u.role, CASE WHEN a.changed_by IN (N'system',N'studyhub-seed') THEN 'system' ELSE 'unlinked' END) AS actor_role,
    a.changed_at
FROM dbo.audit_logs a
LEFT JOIN dbo.users u ON u.id = a.user_id;
GO

-- Danh mục đăng ký chỉ trả thông tin công khai và trạng thái của chính sinh viên.
CREATE OR ALTER VIEW dbo.v_registration AS
SELECT h.id,h.section_code,m.name AS subject_name,m.code AS subject_code,m.credits,
       k.semester_code AS semester,h.capacity,
       (SELECT COUNT(*) FROM dbo.enrollments e WHERE e.section_id=h.id) AS occupied,
       (SELECT STRING_AGG(t.full_name,N', ') FROM dbo.teaching_assignments ta
          JOIN dbo.teachers t ON t.id=ta.teacher_id WHERE ta.section_id=h.id) AS instructors,
       CASE WHEN g.id IS NOT NULL THEN 'graded' WHEN mine.id IS NOT NULL THEN 'joined'
            WHEN EXISTS(SELECT 1 FROM dbo.enrollments e JOIN dbo.course_sections x ON x.id=e.section_id
                        WHERE e.student_id=s.id AND x.subject_id=h.subject_id AND x.semester_id=k.id)
            THEN 'duplicate' ELSE 'available' END AS state
FROM dbo.fn_session_user() a JOIN dbo.students s ON s.user_id=a.user_id
CROSS JOIN dbo.course_sections h
JOIN dbo.semesters k ON k.id=h.semester_id
JOIN dbo.subjects m ON m.id=h.subject_id
LEFT JOIN dbo.enrollments mine ON mine.section_id=h.id AND mine.student_id=s.id
LEFT JOIN dbo.grades g ON g.enrollment_id=mine.id
WHERE a.role='student' AND k.status='open' AND k.registration_open=1;
GO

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

-- ============================================================================
-- 07_Triggers.sql
-- 11 Triggers xử lý theo tập bản ghi (set-based, hỗ trợ thao tác nhiều dòng)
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
        JOIN dbo.course_sections h ON h.subject_id=d.id
        JOIN dbo.enrollments e ON e.section_id=h.id
        JOIN dbo.grades g ON g.enrollment_id=e.id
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
        WHERE d.status='locked' OR EXISTS (
            SELECT 1 FROM dbo.semesters k WITH(HOLDLOCK)
            JOIN dbo.course_sections h ON h.semester_id=k.id
            JOIN dbo.enrollments e ON e.section_id=h.id
            WHERE e.id IN (d.enrollment_id,i.enrollment_id) AND k.status='locked'
        )
    )
        THROW 50022, N'Bản ghi điểm đã bị khóa (locked), không thể chỉnh sửa!', 1;

    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.id=i.id WHERE i.enrollment_id<>d.enrollment_id)
        THROW 50070, N'Không thể chuyển điểm sang lượt học khác.',1;

    UPDATE g
    SET g.score      = i.score,
        g.status     = i.status,
        g.updated_at = SYSDATETIME()
    FROM dbo.grades g
    INNER JOIN inserted i ON i.id = g.id;
END;
GO

-- Bảo vệ cả dòng chưa tồn tại khi chốt và thao tác xóa dây chuyền từ bảng sinh viên.
CREATE OR ALTER TRIGGER dbo.trg_grades_guard_semester
ON dbo.grades AFTER INSERT, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted WHERE status='locked') OR EXISTS (
        SELECT 1 FROM dbo.semesters k WITH(HOLDLOCK)
        JOIN dbo.course_sections h ON h.semester_id=k.id
        JOIN dbo.enrollments e ON e.section_id=h.id
        JOIN (SELECT enrollment_id FROM inserted UNION SELECT enrollment_id FROM deleted) t ON t.enrollment_id=e.id
        WHERE k.status='locked'
    )
        THROW 50053, N'Không thể thêm hoặc xóa điểm của học kỳ đã khóa!', 1;
END;
GO

-- [TV4 - Trigger 6] Tự động ghi lịch sử thay đổi điểm vào audit_logs (hỗ trợ nhiều dòng)
CREATE OR ALTER TRIGGER dbo.trg_grades_after_update_log
ON dbo.grades
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_actor_id INT, @v_actor NVARCHAR(100) = ORIGINAL_LOGIN();
    SELECT @v_actor_id=user_id, @v_actor=email FROM dbo.fn_session_user();

    INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
    SELECT
        'grades',
        'UPDATE_GRADE',
        i.id,
        CONCAT(N'score=', CAST(d.score AS NVARCHAR(10)), N', status=', d.status),
        CONCAT(N'score=', CAST(i.score AS NVARCHAR(10)), N', status=', i.status),
        @v_actor_id, @v_actor
    FROM inserted i
    INNER JOIN deleted d ON d.id = i.id
    WHERE i.score <> d.score OR i.status <> d.status;
END;
GO

-- [TV5 - Trigger 7] Không cho phép xóa tài khoản Giáo vụ khoa (admin) cuối cùng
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
            THROW 50023, N'Không thể xóa tài khoản Giáo vụ khoa (admin) cuối cùng của hệ thống!', 1;
    END

    DELETE u
    FROM dbo.users u
    INNER JOIN deleted d ON u.id = d.id;
END;
GO

-- Kiểm tra cả kỳ cũ và kỳ mới để không thể đổi kỳ nhằm sửa dữ liệu đã chốt.
CREATE OR ALTER TRIGGER dbo.trg_course_sections_guard_semester
ON dbo.course_sections
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM dbo.semesters k WITH (HOLDLOCK)
        JOIN (SELECT semester_id FROM inserted UNION SELECT semester_id FROM deleted) t ON t.semester_id=k.id
        WHERE k.status = 'locked'
    )
        THROW 50066, N'Không thể thay đổi lớp học phần của học kỳ đã khóa.', 1;
    IF EXISTS(SELECT 1 FROM inserted i JOIN deleted d ON d.id=i.id
              WHERE (i.semester_id<>d.semester_id OR i.subject_id<>d.subject_id)
                AND (EXISTS(SELECT 1 FROM dbo.enrollments e WITH(HOLDLOCK) WHERE e.section_id=i.id)
                  OR EXISTS(SELECT 1 FROM dbo.teaching_assignments a WITH(HOLDLOCK) WHERE a.section_id=i.id)))
        THROW 50071,N'Lớp đã phân công hoặc có sinh viên không thể đổi môn hay học kỳ.',1;
    IF EXISTS(SELECT 1 FROM inserted i WHERE i.capacity<(SELECT COUNT(*) FROM dbo.enrollments e WITH(HOLDLOCK) WHERE e.section_id=i.id))
        THROW 50064,N'Sức chứa nhỏ hơn sĩ số hiện tại.',1;
END;
GO

-- Kiểm tra cả kỳ cũ và kỳ mới để không thể đổi kỳ nhằm sửa dữ liệu đã chốt.
CREATE OR ALTER TRIGGER dbo.trg_teaching_assignments_guard_semester
ON dbo.teaching_assignments
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM dbo.semesters k WITH (HOLDLOCK)
        JOIN dbo.course_sections h ON h.semester_id=k.id
        JOIN (SELECT section_id FROM inserted UNION SELECT section_id FROM deleted) t ON t.section_id=h.id
        WHERE k.status = 'locked'
    )
        THROW 50067, N'Không thể thay đổi phân công giảng dạy của học kỳ đã khóa.', 1;
END;
GO

-- Bảo vệ cả thao tác trực tiếp nhiều dòng, kể cả khi hai lớp cùng môn thuộc cùng kỳ.
CREATE OR ALTER TRIGGER dbo.trg_enrollments_guard
ON dbo.enrollments AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.id=i.id
               WHERE i.student_id<>d.student_id OR i.section_id<>d.section_id)
        THROW 50070,N'Không thể đổi sinh viên hay lớp của lượt học hiện có.',1;
    IF EXISTS (SELECT 1 FROM (SELECT section_id FROM inserted UNION SELECT section_id FROM deleted) t
               JOIN dbo.course_sections h WITH(UPDLOCK,HOLDLOCK) ON h.id=t.section_id
               JOIN dbo.semesters k WITH(HOLDLOCK) ON k.id=h.semester_id WHERE k.status='locked')
        THROW 50051,N'Học kỳ đã khóa.',1;
    IF EXISTS (SELECT 1 FROM dbo.enrollments e WITH(UPDLOCK,HOLDLOCK)
               JOIN dbo.course_sections h ON h.id=e.section_id
               WHERE e.student_id IN (SELECT student_id FROM inserted)
               GROUP BY e.student_id,h.subject_id,h.semester_id HAVING COUNT(*)>1)
        THROW 50063,N'Sinh viên đã học môn này trong kỳ.',1;
    IF EXISTS (SELECT 1 FROM dbo.course_sections h JOIN dbo.enrollments e WITH(UPDLOCK,HOLDLOCK) ON e.section_id=h.id
               WHERE h.id IN (SELECT section_id FROM inserted) GROUP BY h.id,h.capacity HAVING COUNT(*)>h.capacity)
        THROW 50064,N'Lớp học phần đã đủ sĩ số.',1;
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
