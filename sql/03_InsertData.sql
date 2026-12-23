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
