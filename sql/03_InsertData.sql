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
