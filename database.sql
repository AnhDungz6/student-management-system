-- ============================================================================
-- HỆ THỐNG QUẢN LÝ SINH VIÊN (STUDYHUB) - ĐỒ ÁN MÔN HỆ QUẢN TRỊ CSDL (HQTCSDL)
-- Tương thích: MariaDB 10.4+ (XAMPP) / MySQL 8.0+
-- Bao gồm:
--   1. 8 Bảng chuẩn hóa (users, teachers, classes, students, subjects,
--      teaching_assignments, grades, audit_logs)
--   2. Dữ liệu mẫu đầy đủ cho 3 vai trò (admin, teacher, student)
--   3. 25 Đối tượng CSDL (5 Thành viên x 5 loại):
--      - 5 Functions   (TV1..TV5)
--      - 5 Views       (TV1..TV5)
--      - 5 Procedures  (TV1..TV5)
--      - 5 Triggers    (TV1..TV5) (+2 trigger đồng bộ sĩ số lớp)
--      - 5 Transactions (TV1..TV5)
--   4. Mô hình phân quyền RBAC ở tầng CSDL (CREATE ROLE, CREATE USER, GRANT)
-- ============================================================================

DROP DATABASE IF EXISTS studyhub_hqtcsdl;
CREATE DATABASE studyhub_hqtcsdl
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE studyhub_hqtcsdl;

-- ============================================================================
-- PHẦN 1: THIẾT KẾ 8 BẢNG CƠ SỞ DỮ LIỆU
-- ============================================================================

-- 1. Bảng users (Tài khoản đăng nhập: admin, teacher, student)
CREATE TABLE users (
    id         INT PRIMARY KEY AUTO_INCREMENT,
    fullname   VARCHAR(100) NOT NULL,
    email      VARCHAR(100) NOT NULL UNIQUE,
    password   VARCHAR(255) NOT NULL,
    role       ENUM('admin', 'teacher', 'student') NOT NULL DEFAULT 'student',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Bảng teachers (Giảng viên)
CREATE TABLE teachers (
    id           INT PRIMARY KEY AUTO_INCREMENT,
    user_id      INT NULL UNIQUE,
    teacher_code VARCHAR(50) NOT NULL UNIQUE,
    full_name    VARCHAR(100) NOT NULL,
    email        VARCHAR(100) NULL UNIQUE,
    department   VARCHAR(100) NOT NULL DEFAULT 'Công nghệ thông tin',
    CONSTRAINT fk_teachers_users
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Bảng classes (Lớp học - có sĩ số tối đa & sĩ số hiện tại)
CREATE TABLE classes (
    id               INT PRIMARY KEY AUTO_INCREMENT,
    class_code       VARCHAR(50) NOT NULL UNIQUE,
    class_name       VARCHAR(100) NOT NULL,
    max_students     INT NOT NULL DEFAULT 50,
    current_students INT NOT NULL DEFAULT 0,
    advisor_id       INT NULL,
    CONSTRAINT chk_classes_max CHECK (max_students > 0),
    CONSTRAINT chk_classes_current CHECK (current_students >= 0),
    CONSTRAINT fk_classes_advisor
        FOREIGN KEY (advisor_id) REFERENCES teachers(id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Bảng students (Sinh viên - liên kết user_id và class_id)
CREATE TABLE students (
    id            INT PRIMARY KEY AUTO_INCREMENT,
    user_id       INT NULL UNIQUE,
    student_code  VARCHAR(50) NOT NULL UNIQUE,
    full_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(100) DEFAULT NULL,
    phone         VARCHAR(20) DEFAULT NULL,
    class_id      INT NULL,
    class_name    VARCHAR(50) DEFAULT NULL,
    date_of_birth DATE DEFAULT NULL,
    gender        VARCHAR(10) DEFAULT NULL,
    CONSTRAINT fk_students_users
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_students_classes
        FOREIGN KEY (class_id) REFERENCES classes(id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Bảng subjects (Môn học)
CREATE TABLE subjects (
    id      INT PRIMARY KEY AUTO_INCREMENT,
    code    VARCHAR(50) NOT NULL UNIQUE,
    name    VARCHAR(100) NOT NULL,
    credits INT NOT NULL,
    CONSTRAINT chk_subjects_credits CHECK (credits > 0 AND credits <= 15)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Bảng teaching_assignments (Phân công giảng dạy)
CREATE TABLE teaching_assignments (
    id         INT PRIMARY KEY AUTO_INCREMENT,
    teacher_id INT NOT NULL,
    subject_id INT NOT NULL,
    class_id   INT NOT NULL,
    semester   VARCHAR(20) NOT NULL DEFAULT '2025-1',
    CONSTRAINT uq_teaching_assignment UNIQUE (teacher_id, subject_id, class_id, semester),
    CONSTRAINT fk_ta_teacher
        FOREIGN KEY (teacher_id) REFERENCES teachers(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_ta_subject
        FOREIGN KEY (subject_id) REFERENCES subjects(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_ta_class
        FOREIGN KEY (class_id) REFERENCES classes(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Bảng grades (Điểm số - có UNIQUE, học kỳ, trạng thái khóa)
CREATE TABLE grades (
    id         INT PRIMARY KEY AUTO_INCREMENT,
    student_id INT NOT NULL,
    subject_id INT NOT NULL,
    semester   VARCHAR(20) NOT NULL DEFAULT '2025-1',
    score      DECIMAL(4,2) NOT NULL,
    status     ENUM('open', 'locked') NOT NULL DEFAULT 'open',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_grades_student_subject_sem UNIQUE (student_id, subject_id, semester),
    CONSTRAINT fk_grades_students
        FOREIGN KEY (student_id) REFERENCES students(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_grades_subjects
        FOREIGN KEY (subject_id) REFERENCES subjects(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_grades_score CHECK (score >= 0 AND score <= 10)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Bảng audit_logs (Nhật ký hệ thống - ghi vết bảo mật & thay đổi dữ liệu)
CREATE TABLE audit_logs (
    id         INT PRIMARY KEY AUTO_INCREMENT,
    table_name VARCHAR(50) NOT NULL,
    action     VARCHAR(30) NOT NULL,
    record_id  INT NULL,
    old_value  TEXT NULL,
    new_value  TEXT NULL,
    changed_by VARCHAR(100) NOT NULL DEFAULT 'system',
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Index tối ưu truy vấn thường xuyên
CREATE INDEX idx_students_class_id ON students(class_id);
CREATE INDEX idx_grades_semester_status ON grades(semester, status);
CREATE INDEX idx_audit_logs_table_time ON audit_logs(table_name, changed_at);

-- ============================================================================
-- PHẦN 2: DỮ LIỆU MẪU (SEED DATA)
-- Mật khẩu mặc định:
--   Admin  : admin@studyhub.edu.vn   / admin123
--   Teacher: gv.minh@studyhub.edu.vn / teacher123
--            gv.lan@studyhub.edu.vn  / teacher123
--   Student: an@studyhub.edu.vn      / student123
--            binh@studyhub.edu.vn    / student123
-- ============================================================================

INSERT INTO users (id, fullname, email, password, role) VALUES
(1, 'Quản trị viên Hệ thống', 'admin@studyhub.edu.vn',   '$2y$10$mEBVpgtoZ4gYT03zEspL.eruBa82ljHYNIcRD6Kk0bAFqN.4PbdcW', 'admin'),
(2, 'TS. Nguyễn Hoàng Minh',  'gv.minh@studyhub.edu.vn', '$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher'),
(3, 'ThS. Phạm Thị Lan',      'gv.lan@studyhub.edu.vn',  '$2y$10$AUUnMtIba48R3z4JFNd9yO.s2fVJKUHEPsd12awcQziwqUuuz4uyy', 'teacher'),
(4, 'Nguyễn Văn An',          'an@studyhub.edu.vn',      '$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student'),
(5, 'Trần Thị Bình',          'binh@studyhub.edu.vn',    '$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student'),
(6, 'Lê Minh Cường',          'cuong@studyhub.edu.vn',   '$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', 'student');

INSERT INTO teachers (id, user_id, teacher_code, full_name, email, department) VALUES
(1, 2, 'GV001', 'TS. Nguyễn Hoàng Minh', 'gv.minh@studyhub.edu.vn', 'Hệ thống thông tin'),
(2, 3, 'GV002', 'ThS. Phạm Thị Lan',     'gv.lan@studyhub.edu.vn',  'Khoa học máy tính');

INSERT INTO classes (id, class_code, class_name, max_students, current_students, advisor_id) VALUES
(1, 'CNTT01', 'Công nghệ thông tin 01', 40, 0, 1),
(2, 'CNTT02', 'Công nghệ thông tin 02', 40, 0, 2),
(3, 'HTTT01', 'Hệ thống thông tin 01',  35, 0, 1);

INSERT INTO students (id, user_id, student_code, full_name, email, phone, class_id, class_name, date_of_birth, gender) VALUES
(1, 4, 'SV001', 'Nguyễn Văn An',  'an@studyhub.edu.vn',    '0901234567', 1, 'CNTT01', '2004-03-15', 'Nam'),
(2, 5, 'SV002', 'Trần Thị Bình',  'binh@studyhub.edu.vn',  '0912345678', 1, 'CNTT01', '2004-07-22', 'Nữ'),
(3, 6, 'SV003', 'Lê Minh Cường',  'cuong@studyhub.edu.vn', '0923456789', 2, 'CNTT02', '2003-11-05', 'Nam'),
(4, NULL, 'SV004', 'Phạm Gia Huy',  'huy@studyhub.edu.vn',   '0934567890', 2, 'CNTT02', '2004-01-18', 'Nam'),
(5, NULL, 'SV005', 'Đỗ Thu Trang',  'trang@studyhub.edu.vn', '0945678901', 3, 'HTTT01', '2004-09-10', 'Nữ');

UPDATE classes c
SET c.current_students = (SELECT COUNT(*) FROM students s WHERE s.class_id = c.id);

INSERT INTO subjects (id, code, name, credits) VALUES
(1, 'MH01', 'Lập trình PHP MVC',              3),
(2, 'MH02', 'Hệ quản trị cơ sở dữ liệu',      4),
(3, 'MH03', 'Mạng máy tính',                  3),
(4, 'MH04', 'Cấu trúc dữ liệu và giải thuật', 4),
(5, 'MH05', 'Hệ điều hành',                   3);

INSERT INTO teaching_assignments (teacher_id, subject_id, class_id, semester) VALUES
(1, 1, 1, '2025-1'),
(1, 2, 1, '2025-1'),
(1, 2, 3, '2025-1'),
(2, 3, 1, '2025-1'),
(2, 4, 2, '2025-1');

INSERT INTO grades (student_id, subject_id, semester, score, status) VALUES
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

INSERT INTO audit_logs (table_name, action, record_id, old_value, new_value, changed_by) VALUES
('system', 'INIT', NULL, NULL, 'Khởi tạo cơ sở dữ liệu StudyHub HQTCSDL (8 bảng, 25 đối tượng, RBAC)', 'admin@studyhub.edu.vn');

-- ============================================================================
-- PHẦN 3: 5 FUNCTIONS (TV1 -> TV5)
-- ============================================================================
DELIMITER $$

-- [TV1 - Function 1] Đếm số sinh viên hiện tại trong một lớp
DROP FUNCTION IF EXISTS fn_count_students_in_class$$
CREATE FUNCTION fn_count_students_in_class(p_class_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;
    SELECT COUNT(*) INTO v_total
    FROM students
    WHERE class_id = p_class_id;
    RETURN v_total;
END$$

-- [TV2 - Function 2] Tính tỷ lệ qua môn (%) của một môn học (điểm >= 4.0)
DROP FUNCTION IF EXISTS fn_get_subject_pass_rate$$
CREATE FUNCTION fn_get_subject_pass_rate(p_subject_id INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_passed INT DEFAULT 0;

    SELECT COUNT(*),
           COALESCE(SUM(CASE WHEN score >= 4.0 THEN 1 ELSE 0 END), 0)
    INTO v_total, v_passed
    FROM grades
    WHERE subject_id = p_subject_id;

    IF v_total = 0 THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND((v_passed / v_total) * 100, 2);
END$$

-- [TV3 - Function 3] Quy đổi điểm thang 10 sang điểm chữ (A, B+, B, C+, C, D+, D, F)
DROP FUNCTION IF EXISTS fn_score_to_letter$$
CREATE FUNCTION fn_score_to_letter(p_score DECIMAL(4,2))
RETURNS VARCHAR(2)
DETERMINISTIC
NO SQL
BEGIN
    IF p_score IS NULL THEN RETURN '-';
    ELSEIF p_score >= 8.50 THEN RETURN 'A';
    ELSEIF p_score >= 8.00 THEN RETURN 'B+';
    ELSEIF p_score >= 7.00 THEN RETURN 'B';
    ELSEIF p_score >= 6.50 THEN RETURN 'C+';
    ELSEIF p_score >= 5.50 THEN RETURN 'C';
    ELSEIF p_score >= 5.00 THEN RETURN 'D+';
    ELSEIF p_score >= 4.00 THEN RETURN 'D';
    ELSE RETURN 'F';
    END IF;
END$$

-- [TV4 - Function 4] Tính GPA trung bình tích lũy có trọng số tín chỉ của sinh viên
DROP FUNCTION IF EXISTS fn_calc_student_gpa$$
CREATE FUNCTION fn_calc_student_gpa(p_student_id INT)
RETURNS DECIMAL(4,2)
READS SQL DATA
BEGIN
    DECLARE v_weighted_sum DECIMAL(12,2) DEFAULT 0.00;
    DECLARE v_total_credits INT DEFAULT 0;

    SELECT COALESCE(SUM(g.score * sub.credits), 0),
           COALESCE(SUM(sub.credits), 0)
    INTO v_weighted_sum, v_total_credits
    FROM grades g
    INNER JOIN subjects sub ON sub.id = g.subject_id
    WHERE g.student_id = p_student_id;

    IF v_total_credits = 0 THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND(v_weighted_sum / v_total_credits, 2);
END$$

-- [TV5 - Function 5] Kiểm tra giảng viên có quyền nhập/sửa điểm cho môn học, lớp & học kỳ không
DROP FUNCTION IF EXISTS fn_check_teacher_permission$$
CREATE FUNCTION fn_check_teacher_permission(
    p_teacher_id INT,
    p_subject_id INT,
    p_class_id   INT,
    p_semester   VARCHAR(20)
)
RETURNS TINYINT
READS SQL DATA
BEGIN
    DECLARE v_cnt INT DEFAULT 0;
    SELECT COUNT(*) INTO v_cnt
    FROM teaching_assignments
    WHERE teacher_id = p_teacher_id
      AND subject_id = p_subject_id
      AND class_id = p_class_id
      AND (p_semester IS NULL OR TRIM(p_semester) = '' OR semester = p_semester);

    RETURN IF(v_cnt > 0, 1, 0);
END$$

DELIMITER ;

-- ============================================================================
-- PHẦN 4: 5 VIEWS (TV1 -> TV5) - SQL SECURITY DEFINER để hỗ trợ RBAC
-- ============================================================================

-- [TV1 - View 1] Tổng quan sinh viên kèm thông tin lớp, tín chỉ tích lũy và GPA
CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_student_overview AS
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
    COALESCE(SUM(CASE WHEN g.score >= 4.0 THEN sub.credits ELSE 0 END), 0) AS earned_credits,
    fn_calc_student_gpa(s.id) AS gpa
FROM students s
LEFT JOIN classes c ON c.id = s.class_id
LEFT JOIN grades g ON g.student_id = s.id
LEFT JOIN subjects sub ON sub.id = g.subject_id
GROUP BY
    s.id, s.user_id, s.student_code, s.full_name, s.email, s.phone,
    s.class_id, c.class_code, c.class_name, s.class_name, s.date_of_birth, s.gender;

-- [TV2 - View 2] Thống kê môn học (số SV học, điểm TB, min/max, tỷ lệ qua môn)
CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_subject_statistics AS
SELECT
    sub.id,
    sub.code,
    sub.name,
    sub.credits,
    COUNT(g.id) AS student_count,
    COALESCE(ROUND(AVG(g.score), 2), 0.00) AS avg_score,
    COALESCE(MAX(g.score), 0.00) AS max_score,
    COALESCE(MIN(g.score), 0.00) AS min_score,
    fn_get_subject_pass_rate(sub.id) AS pass_rate
FROM subjects sub
LEFT JOIN grades g ON g.subject_id = sub.id
GROUP BY sub.id, sub.code, sub.name, sub.credits;

-- [TV3 - View 3] Bảng điểm chi tiết (SV, lớp, môn, học kỳ, điểm số, điểm chữ, trạng thái)
CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_grade_details AS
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
    fn_score_to_letter(g.score) AS letter_grade,
    CASE WHEN g.score >= 4.00 THEN 'Đạt' ELSE 'Trượt' END AS result_label,
    g.status,
    g.updated_at
FROM grades g
INNER JOIN students s ON s.id = g.student_id
LEFT JOIN classes c ON c.id = s.class_id
INNER JOIN subjects sub ON sub.id = g.subject_id;

-- [TV4 - View 4] Bảng xếp hạng GPA và xếp loại học lực theo sinh viên
CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_student_gpa_ranking AS
SELECT
    s.id AS student_id,
    s.student_code,
    s.full_name,
    s.class_id,
    COALESCE(c.class_code, s.class_name) AS class_code,
    COUNT(g.id) AS graded_subjects,
    COALESCE(SUM(CASE WHEN g.score >= 4.00 THEN sub.credits ELSE 0 END), 0) AS earned_credits,
    fn_calc_student_gpa(s.id) AS gpa,
    CASE
        WHEN COUNT(g.id) = 0 THEN 'Chưa có điểm'
        WHEN fn_calc_student_gpa(s.id) >= 9.00 THEN 'Xuất sắc'
        WHEN fn_calc_student_gpa(s.id) >= 8.00 THEN 'Giỏi'
        WHEN fn_calc_student_gpa(s.id) >= 6.50 THEN 'Khá'
        WHEN fn_calc_student_gpa(s.id) >= 5.00 THEN 'Trung bình'
        ELSE 'Yếu'
    END AS academic_rank
FROM students s
LEFT JOIN classes c ON c.id = s.class_id
LEFT JOIN grades g ON g.student_id = s.id
LEFT JOIN subjects sub ON sub.id = g.subject_id
GROUP BY s.id, s.student_code, s.full_name, s.class_id, c.class_code, s.class_name
ORDER BY gpa DESC, earned_credits DESC, s.student_code ASC;

-- [TV5 - View 5] Nhật ký kiểm toán hệ thống (Audit Logs)
CREATE OR REPLACE SQL SECURITY DEFINER VIEW v_audit_log_report AS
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
FROM audit_logs a
LEFT JOIN users u ON u.email = a.changed_by
ORDER BY a.changed_at DESC, a.id DESC;

-- ============================================================================
-- PHẦN 5: 5 STORED PROCEDURES NGHIỆP VỤ (TV1 -> TV5)
-- ============================================================================
DELIMITER $$

-- [TV1 - Procedure 1] Tìm kiếm & lọc sinh viên theo từ khóa và lớp
DROP PROCEDURE IF EXISTS sp_search_students$$
CREATE PROCEDURE sp_search_students(
    IN p_keyword  VARCHAR(100),
    IN p_class_id INT
)
SQL SECURITY DEFINER
BEGIN
    SET p_keyword = TRIM(COALESCE(p_keyword, ''));
    SELECT *
    FROM v_student_overview
    WHERE (p_class_id IS NULL OR p_class_id = 0 OR class_id = p_class_id)
      AND (
          p_keyword = ''
          OR student_code LIKE CONCAT('%', p_keyword, '%')
          OR full_name    LIKE CONCAT('%', p_keyword, '%')
          OR email        LIKE CONCAT('%', p_keyword, '%')
          OR class_code   LIKE CONCAT('%', p_keyword, '%')
      )
    ORDER BY id ASC;
END$$

-- [TV2 - Procedure 2] Phân công giảng viên dạy môn học cho một lớp trong học kỳ
DROP PROCEDURE IF EXISTS sp_assign_teacher_subject$$
CREATE PROCEDURE sp_assign_teacher_subject(
    IN p_teacher_id INT,
    IN p_subject_id INT,
    IN p_class_id   INT,
    IN p_semester   VARCHAR(20)
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_exists INT DEFAULT 0;

    IF p_semester IS NULL OR TRIM(p_semester) = '' THEN
        SET p_semester = '2025-1';
    END IF;

    SELECT COUNT(*) INTO v_exists
    FROM teaching_assignments
    WHERE teacher_id = p_teacher_id
      AND subject_id = p_subject_id
      AND class_id = p_class_id
      AND semester = p_semester;

    IF v_exists > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phân công giảng dạy này đã tồn tại trong học kỳ!';
    END IF;

    INSERT INTO teaching_assignments (teacher_id, subject_id, class_id, semester)
    VALUES (p_teacher_id, p_subject_id, p_class_id, p_semester);
END$$

-- [TV3 - Procedure 3] Thêm / cập nhật điểm có kiểm tra quyền giảng viên & khóa điểm
DROP PROCEDURE IF EXISTS sp_upsert_grade$$
CREATE PROCEDURE sp_upsert_grade(
    IN p_student_id INT,
    IN p_subject_id INT,
    IN p_semester   VARCHAR(20),
    IN p_score      DECIMAL(4,2),
    IN p_actor_role VARCHAR(20),
    IN p_teacher_id INT
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_class_id INT DEFAULT NULL;
    DECLARE v_grade_id INT DEFAULT NULL;
    DECLARE v_status   VARCHAR(20) DEFAULT NULL;

    IF p_semester IS NULL OR TRIM(p_semester) = '' THEN
        SET p_semester = '2025-1';
    END IF;

    IF p_score < 0 OR p_score > 10 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Điểm số phải nằm trong khoảng từ 0 đến 10!';
    END IF;

    SELECT class_id INTO v_class_id
    FROM students
    WHERE id = p_student_id
    LIMIT 1;

    IF p_actor_role = 'teacher' THEN
        IF p_teacher_id IS NULL OR v_class_id IS NULL
           OR fn_check_teacher_permission(p_teacher_id, p_subject_id, v_class_id, p_semester) = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Giảng viên không được phân công giảng dạy môn học cho lớp của sinh viên này trong học kỳ!';
        END IF;
    ELSEIF p_actor_role <> 'admin' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tài khoản không có quyền nhập hoặc sửa điểm!';
    END IF;

    SELECT id, status INTO v_grade_id, v_status
    FROM grades
    WHERE student_id = p_student_id
      AND subject_id = p_subject_id
      AND semester = p_semester
    LIMIT 1;

    IF v_grade_id IS NOT NULL THEN
        IF v_status = 'locked' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Điểm môn học này đã bị khóa, không thể chỉnh sửa!';
        END IF;
        UPDATE grades SET score = p_score WHERE id = v_grade_id;
    ELSE
        INSERT INTO grades (student_id, subject_id, semester, score, status)
        VALUES (p_student_id, p_subject_id, p_semester, p_score, 'open');
    END IF;
END$$

-- [TV4 - Procedure 4] Báo cáo tổng hợp kết quả học tập theo lớp và học kỳ
DROP PROCEDURE IF EXISTS sp_get_class_report$$
CREATE PROCEDURE sp_get_class_report(
    IN p_class_id INT,
    IN p_semester VARCHAR(20)
)
SQL SECURITY DEFINER
BEGIN
    SELECT
        c.id AS class_id,
        c.class_code,
        c.class_name,
        c.current_students,
        c.max_students,
        COUNT(g.id) AS total_grade_entries,
        COALESCE(ROUND(AVG(g.score), 2), 0.00) AS avg_score,
        COALESCE(SUM(CASE WHEN g.score >= 8.00 THEN 1 ELSE 0 END), 0) AS excellent_count,
        COALESCE(SUM(CASE WHEN g.score >= 4.00 THEN 1 ELSE 0 END), 0) AS passed_count,
        COALESCE(SUM(CASE WHEN g.score < 4.00 THEN 1 ELSE 0 END), 0) AS failed_count
    FROM classes c
    LEFT JOIN students s ON s.class_id = c.id
    LEFT JOIN grades g ON g.student_id = s.id
        AND (p_semester IS NULL OR p_semester = '' OR g.semester = p_semester)
    WHERE (p_class_id IS NULL OR p_class_id = 0 OR c.id = p_class_id)
    GROUP BY c.id, c.class_code, c.class_name, c.current_students, c.max_students
    ORDER BY c.class_code ASC;
END$$

-- [TV5 - Procedure 5] Lấy bảng điểm & hồ sơ cá nhân của đúng sinh viên đang đăng nhập (Row-Level Security + xác minh @app_current_user)
DROP PROCEDURE IF EXISTS sp_get_student_transcript$$
CREATE PROCEDURE sp_get_student_transcript(
    IN p_user_id INT
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_user_email VARCHAR(100) DEFAULT NULL;

    SELECT email INTO v_user_email
    FROM users
    WHERE id = p_user_id
    LIMIT 1;

    -- Neu ket noi bang db_student (dung USER() vi trong SP DEFINER thi CURRENT_USER() la root), bat buoc @app_current_user phai khop email cua p_user_id
    IF USER() LIKE 'db_student@%' THEN
        IF @app_current_user IS NULL OR v_user_email IS NULL
           OR (LOWER(CAST(@app_current_user AS CHAR CHARACTER SET utf8mb4)) COLLATE utf8mb4_unicode_ci
               <> LOWER(v_user_email) COLLATE utf8mb4_unicode_ci) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Không được phép truy xuất bảng điểm của sinh viên khác!';
        END IF;
    END IF;

    -- Result Set 1: Bảng điểm cá nhân của đúng sinh viên đang đăng nhập
    SELECT *
    FROM v_grade_details
    WHERE student_user_id = p_user_id
    ORDER BY semester DESC, subject_code ASC;

    -- Result Set 2: Hồ sơ tổng quan (GPA, tín chỉ, ngày sinh, giới tính) của đúng sinh viên đó
    SELECT id, user_id, student_code, full_name, email, phone,
           date_of_birth, gender,
           class_id, class_code, class_full_name, total_subjects, earned_credits, gpa
    FROM v_student_overview
    WHERE user_id = p_user_id
    LIMIT 1;
END$$

-- Thủ tục bảo mật đổi mật khẩu cá nhân (tự xác minh danh tính người gọi ở tầng CSDL)
DROP PROCEDURE IF EXISTS sp_change_user_password$$
CREATE PROCEDURE sp_change_user_password(
    IN p_user_id       INT,
    IN p_new_pass_hash VARCHAR(255),
    IN p_changed_by    VARCHAR(100)
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_target_email VARCHAR(100) DEFAULT NULL;
    DECLARE v_caller_email VARCHAR(100) DEFAULT NULL;

    SELECT email INTO v_target_email
    FROM users
    WHERE id = p_user_id
    LIMIT 1;

    IF v_target_email IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tài khoản cần đổi mật khẩu không tồn tại!';
    END IF;

    SET v_caller_email = COALESCE(NULLIF(@app_current_user, ''), NULLIF(p_changed_by, ''));

    -- Khi khong phai root/db_admin (dung USER() de lay dung nguoi goi trong SP DEFINER), chi duoc doi mat khau cua chinh minh
    IF USER() NOT LIKE 'root@%' AND USER() NOT LIKE 'db_admin@%' THEN
        IF v_caller_email IS NULL
           OR (LOWER(CAST(v_caller_email AS CHAR CHARACTER SET utf8mb4)) COLLATE utf8mb4_unicode_ci
               <> LOWER(v_target_email) COLLATE utf8mb4_unicode_ci) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Bạn chỉ được phép đổi mật khẩu cho chính tài khoản của mình!';
        END IF;
    END IF;

    UPDATE users
    SET password = p_new_pass_hash
    WHERE id = p_user_id;

    INSERT INTO audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
    VALUES ('users', 'CHANGE_PASSWORD', p_user_id, '***', 'PASSWORD_UPDATED', COALESCE(v_caller_email, CURRENT_USER()));
END$$

DELIMITER ;

-- ============================================================================
-- PHẦN 6: 5 TRIGGERS CHÍNH (TV1 -> TV5) + 2 TRIGGER ĐỒNG BỘ SĨ SỐ
-- ============================================================================
DELIMITER $$

-- [TV1 - Trigger 1] Tự động tăng sĩ số lớp khi thêm sinh viên mới
DROP TRIGGER IF EXISTS trg_students_after_insert$$
CREATE TRIGGER trg_students_after_insert
AFTER INSERT ON students
FOR EACH ROW
BEGIN
    IF NEW.class_id IS NOT NULL THEN
        UPDATE classes
        SET current_students = current_students + 1
        WHERE id = NEW.class_id;
    END IF;
END$$

-- Trigger bổ trợ đồng bộ sĩ số khi chuyển lớp / xóa sinh viên
DROP TRIGGER IF EXISTS trg_students_after_update$$
CREATE TRIGGER trg_students_after_update
AFTER UPDATE ON students
FOR EACH ROW
BEGIN
    IF NOT (OLD.class_id <=> NEW.class_id) THEN
        IF OLD.class_id IS NOT NULL THEN
            UPDATE classes
            SET current_students = GREATEST(0, current_students - 1)
            WHERE id = OLD.class_id;
        END IF;
        IF NEW.class_id IS NOT NULL THEN
            UPDATE classes
            SET current_students = current_students + 1
            WHERE id = NEW.class_id;
        END IF;
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_students_after_delete$$
CREATE TRIGGER trg_students_after_delete
AFTER DELETE ON students
FOR EACH ROW
BEGIN
    IF OLD.class_id IS NOT NULL THEN
        UPDATE classes
        SET current_students = GREATEST(0, current_students - 1)
        WHERE id = OLD.class_id;
    END IF;
END$$

-- [TV2 - Trigger 2] Chặn xóa môn học nếu môn học đã có bản ghi điểm
DROP TRIGGER IF EXISTS trg_subjects_before_delete$$
CREATE TRIGGER trg_subjects_before_delete
BEFORE DELETE ON subjects
FOR EACH ROW
BEGIN
    DECLARE v_grade_count INT DEFAULT 0;
    SELECT COUNT(*) INTO v_grade_count
    FROM grades
    WHERE subject_id = OLD.id;

    IF v_grade_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Không thể xóa môn học vì đã có sinh viên được ghi nhận điểm!';
    END IF;
END$$

-- [TV3 - Trigger 3] Kiểm tra điểm 0-10 & chặn sửa khi điểm đã bị khóa (status = 'locked')
DROP TRIGGER IF EXISTS trg_grades_before_update$$
CREATE TRIGGER trg_grades_before_update
BEFORE UPDATE ON grades
FOR EACH ROW
BEGIN
    IF NEW.score < 0 OR NEW.score > 10 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Điểm số không hợp lệ! Vui lòng nhập điểm từ 0 đến 10.';
    END IF;

    IF OLD.status = 'locked' AND NEW.status = 'locked' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Bản ghi điểm đã bị khóa (locked), không thể chỉnh sửa!';
    END IF;
END$$

-- [TV4 - Trigger 4] Tự động ghi lịch sử thay đổi điểm vào audit_logs khi cập nhật điểm
DROP TRIGGER IF EXISTS trg_grades_after_update_log$$
CREATE TRIGGER trg_grades_after_update_log
AFTER UPDATE ON grades
FOR EACH ROW
BEGIN
    IF OLD.score <> NEW.score OR OLD.status <> NEW.status THEN
        INSERT INTO audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
        VALUES (
            'grades',
            'UPDATE_GRADE',
            NEW.id,
            CONCAT('score=', OLD.score, ', status=', OLD.status),
            CONCAT('score=', NEW.score, ', status=', NEW.status),
            COALESCE(@app_current_user, CURRENT_USER())
        );
    END IF;
END$$

-- [TV5 - Trigger 5] Không cho phép xóa tài khoản Admin cuối cùng của hệ thống
DROP TRIGGER IF EXISTS trg_users_before_delete$$
CREATE TRIGGER trg_users_before_delete
BEFORE DELETE ON users
FOR EACH ROW
BEGIN
    DECLARE v_admin_count INT DEFAULT 0;
    IF OLD.role = 'admin' THEN
        SELECT COUNT(*) INTO v_admin_count
        FROM users
        WHERE role = 'admin';

        IF v_admin_count <= 1 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Không thể xóa tài khoản Quản trị viên (admin) cuối cùng của hệ thống!';
        END IF;
    END IF;
END$$

DELIMITER ;

-- ============================================================================
-- PHẦN 7: 5 TRANSACTIONS (TV1 -> TV5) - ĐẢM BẢO ACID (COMMIT / ROLLBACK)
-- ============================================================================
DELIMITER $$

-- [TV1 - Transaction 1] Chuyển lớp sinh viên (kiểm tra sĩ số tối đa + đổi lớp + ghi log)
DROP PROCEDURE IF EXISTS sp_tx_transfer_student_class$$
CREATE PROCEDURE sp_tx_transfer_student_class(
    IN p_student_id   INT,
    IN p_new_class_id INT,
    IN p_changed_by   VARCHAR(100)
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_old_class_id   INT DEFAULT NULL;
    DECLARE v_old_class_code VARCHAR(50) DEFAULT NULL;
    DECLARE v_new_class_code VARCHAR(50) DEFAULT NULL;
    DECLARE v_cur_students   INT DEFAULT 0;
    DECLARE v_max_students   INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT class_id, class_name INTO v_old_class_id, v_old_class_code
    FROM students
    WHERE id = p_student_id
    FOR UPDATE;

    IF v_old_class_id IS NULL AND v_old_class_code IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Không tìm thấy sinh viên cần chuyển lớp!';
    END IF;

    IF v_old_class_id = p_new_class_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sinh viên đang thuộc lớp này rồi!';
    END IF;

    SELECT class_code, current_students, max_students
    INTO v_new_class_code, v_cur_students, v_max_students
    FROM classes
    WHERE id = p_new_class_id
    FOR UPDATE;

    IF v_new_class_code IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lớp đích không tồn tại!';
    END IF;

    IF v_cur_students >= v_max_students THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lớp đích đã đạt sĩ số tối đa, không thể chuyển lớp!';
    END IF;

    UPDATE students
    SET class_id = p_new_class_id,
        class_name = v_new_class_code
    WHERE id = p_student_id;

    INSERT INTO audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
    VALUES (
        'students',
        'TRANSFER_CLASS',
        p_student_id,
        CONCAT('class=', COALESCE(v_old_class_code, 'NONE')),
        CONCAT('class=', v_new_class_code),
        COALESCE(NULLIF(p_changed_by, ''), CURRENT_USER())
    );

    COMMIT;
END$$

-- [TV2 - Transaction 2] Xóa môn học an toàn (ghi log + xóa phân công + xóa môn; lỗi -> ROLLBACK hết)
DROP PROCEDURE IF EXISTS sp_tx_delete_subject_safe$$
CREATE PROCEDURE sp_tx_delete_subject_safe(
    IN p_subject_id INT,
    IN p_changed_by VARCHAR(100)
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_code VARCHAR(50) DEFAULT NULL;
    DECLARE v_name VARCHAR(100) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT code, name INTO v_code, v_name
    FROM subjects
    WHERE id = p_subject_id
    FOR UPDATE;

    IF v_code IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Không tìm thấy môn học cần xóa!';
    END IF;

    DELETE FROM teaching_assignments WHERE subject_id = p_subject_id;
    DELETE FROM subjects WHERE id = p_subject_id;

    INSERT INTO audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
    VALUES (
        'subjects',
        'DELETE_SUBJECT',
        p_subject_id,
        CONCAT(v_code, ' - ', v_name),
        'DELETED',
        COALESCE(NULLIF(p_changed_by, ''), CURRENT_USER())
    );

    COMMIT;
END$$

-- [TV3 - Transaction 3] Nhập điểm hàng loạt theo chuỗi "SV001:8.5;SV002:9.0" (có kiểm tra phân công GV theo học kỳ; 1 dòng lỗi -> ROLLBACK cả mẻ)
DROP PROCEDURE IF EXISTS sp_tx_batch_import_grades$$
CREATE PROCEDURE sp_tx_batch_import_grades(
    IN p_subject_id INT,
    IN p_semester   VARCHAR(20),
    IN p_payload    TEXT,
    IN p_changed_by VARCHAR(100),
    IN p_actor_role VARCHAR(20),
    IN p_teacher_id INT
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_rest       TEXT;
    DECLARE v_item       VARCHAR(100);
    DECLARE v_sep_pos    INT;
    DECLARE v_code       VARCHAR(50);
    DECLARE v_score_str  VARCHAR(20);
    DECLARE v_score      DECIMAL(4,2);
    DECLARE v_student_id INT;
    DECLARE v_class_id   INT;
    DECLARE v_count      INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_semester IS NULL OR TRIM(p_semester) = '' THEN
        SET p_semester = '2025-1';
    END IF;

    IF p_actor_role NOT IN ('admin', 'teacher') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tài khoản không có quyền nhập điểm hàng loạt!';
    END IF;

    IF p_payload IS NULL OR TRIM(p_payload) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Dữ liệu nhập điểm hàng loạt đang trống!';
    END IF;

    SET @app_current_user = COALESCE(NULLIF(p_changed_by, ''), CURRENT_USER());
    SET v_rest = TRIM(p_payload);

    START TRANSACTION;

    WHILE CHAR_LENGTH(v_rest) > 0 DO
        SET v_sep_pos = LOCATE(';', v_rest);
        IF v_sep_pos > 0 THEN
            SET v_item = TRIM(SUBSTRING(v_rest, 1, v_sep_pos - 1));
            SET v_rest = TRIM(SUBSTRING(v_rest, v_sep_pos + 1));
        ELSE
            SET v_item = TRIM(v_rest);
            SET v_rest = '';
        END IF;

        IF CHAR_LENGTH(v_item) > 0 THEN
            IF LOCATE(':', v_item) = 0 THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sai định dạng! Mỗi mục phải có dạng MaSV:Diem (ví dụ SV001:8.5).';
            END IF;

            SET v_code = UPPER(TRIM(SUBSTRING_INDEX(v_item, ':', 1)));
            SET v_score_str = TRIM(SUBSTRING_INDEX(v_item, ':', -1));

            IF v_score_str NOT REGEXP '^[0-9]+(\\.[0-9]+)?$' THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Giá trị điểm không phải số hợp lệ! Đã ROLLBACK toàn bộ.';
            END IF;

            SET v_score = CAST(v_score_str AS DECIMAL(4,2));
            IF v_score < 0 OR v_score > 10 THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Điểm phải từ 0 đến 10! Đã ROLLBACK toàn bộ mẻ nhập.';
            END IF;

            SET v_student_id = NULL;
            SET v_class_id = NULL;
            SELECT id, class_id INTO v_student_id, v_class_id
            FROM students
            WHERE student_code = v_code
            LIMIT 1;

            IF v_student_id IS NULL THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tồn tại mã sinh viên không hợp lệ trong danh sách! Đã ROLLBACK toàn bộ.';
            END IF;

            IF p_actor_role = 'teacher' THEN
                IF p_teacher_id IS NULL OR v_class_id IS NULL
                   OR fn_check_teacher_permission(p_teacher_id, p_subject_id, v_class_id, p_semester) = 0 THEN
                    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Giảng viên không được phân công giảng dạy môn học cho lớp của sinh viên trong học kỳ này! Đã ROLLBACK toàn bộ.';
                END IF;
            END IF;

            INSERT INTO grades (student_id, subject_id, semester, score, status)
            VALUES (v_student_id, p_subject_id, p_semester, v_score, 'open')
            ON DUPLICATE KEY UPDATE score = VALUES(score);

            SET v_count = v_count + 1;
        END IF;
    END WHILE;

    INSERT INTO audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
    VALUES (
        'grades',
        'BATCH_IMPORT',
        p_subject_id,
        NULL,
        CONCAT('Imported ', v_count, ' grades for semester ', p_semester),
        @app_current_user
    );

    COMMIT;
END$$

-- [TV4 - Transaction 4] Chốt & khóa toàn bộ điểm của một học kỳ
DROP PROCEDURE IF EXISTS sp_tx_lock_semester_grades$$
CREATE PROCEDURE sp_tx_lock_semester_grades(
    IN p_semester   VARCHAR(20),
    IN p_changed_by VARCHAR(100)
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_affected INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_semester IS NULL OR TRIM(p_semester) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vui lòng chọn học kỳ cần chốt điểm!';
    END IF;

    SET @app_current_user = COALESCE(NULLIF(p_changed_by, ''), CURRENT_USER());

    START TRANSACTION;

    SELECT COUNT(*) INTO v_affected
    FROM grades
    WHERE semester = p_semester AND status = 'open';

    IF v_affected = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Không có bản ghi điểm nào đang mở trong học kỳ này để khóa!';
    END IF;

    UPDATE grades
    SET status = 'locked'
    WHERE semester = p_semester AND status = 'open';

    INSERT INTO audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
    VALUES (
        'grades',
        'LOCK_SEMESTER',
        NULL,
        CONCAT('semester=', p_semester, ', open_count=', v_affected),
        'status=locked',
        @app_current_user
    );

    COMMIT;
END$$

-- [TV5 - Transaction 5] Đăng ký sinh viên mới đồng thời tạo tài khoản đăng nhập (users + students + audit_logs)
DROP PROCEDURE IF EXISTS sp_tx_register_student_with_account$$
CREATE PROCEDURE sp_tx_register_student_with_account(
    IN p_student_code  VARCHAR(50),
    IN p_full_name     VARCHAR(100),
    IN p_email         VARCHAR(100),
    IN p_password_hash VARCHAR(255),
    IN p_phone         VARCHAR(20),
    IN p_class_id      INT,
    IN p_date_of_birth DATE,
    IN p_gender        VARCHAR(10),
    IN p_changed_by    VARCHAR(100)
)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_user_id      INT;
    DECLARE v_student_id   INT;
    DECLARE v_class_code   VARCHAR(50) DEFAULT NULL;
    DECLARE v_cur_students INT DEFAULT 0;
    DECLARE v_max_students INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_class_id IS NOT NULL AND p_class_id > 0 THEN
        SELECT class_code, current_students, max_students
        INTO v_class_code, v_cur_students, v_max_students
        FROM classes
        WHERE id = p_class_id
        FOR UPDATE;

        IF v_class_code IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lớp học được chọn không tồn tại!';
        END IF;

        IF v_cur_students >= v_max_students THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lớp học đã đạt sĩ số tối đa!';
        END IF;
    END IF;

    INSERT INTO users (fullname, email, password, role)
    VALUES (p_full_name, LOWER(TRIM(p_email)), p_password_hash, 'student');

    SET v_user_id = LAST_INSERT_ID();

    INSERT INTO students (user_id, student_code, full_name, email, phone, class_id, class_name, date_of_birth, gender)
    VALUES (v_user_id, UPPER(TRIM(p_student_code)), TRIM(p_full_name), LOWER(TRIM(p_email)), p_phone, p_class_id, v_class_code, p_date_of_birth, p_gender);

    SET v_student_id = LAST_INSERT_ID();

    INSERT INTO audit_logs (table_name, action, record_id, old_value, new_value, changed_by)
    VALUES (
        'students',
        'REGISTER_WITH_ACCOUNT',
        v_student_id,
        NULL,
        CONCAT('student_code=', UPPER(TRIM(p_student_code)), ', user_id=', v_user_id, ', class=', COALESCE(v_class_code, 'NONE')),
        COALESCE(NULLIF(p_changed_by, ''), CURRENT_USER())
    );

    COMMIT;
END$$

DELIMITER ;

-- ============================================================================
-- PHẦN 8: MÔ HÌNH PHÂN QUYỀN BẢO MẬT Ở TẦNG HQTCSDL (RBAC - MariaDB 10.4+)
-- ============================================================================

-- 1. Tạo 3 Role tương ứng 3 vai trò nghiệp vụ (reset sạch quyền cũ nếu chạy lại)
DROP ROLE IF EXISTS role_admin;
DROP ROLE IF EXISTS role_teacher;
DROP ROLE IF EXISTS role_student;

CREATE ROLE role_admin;
CREATE ROLE role_teacher;
CREATE ROLE role_student;

-- 2. Phân quyền cho role_admin (Toàn quyền trên CSDL studyhub_hqtcsdl)
GRANT ALL PRIVILEGES ON studyhub_hqtcsdl.* TO role_admin;

-- 3. Phân quyền cho role_teacher (Giảng viên)
--    - Chỉ được SELECT các bảng nghiệp vụ & View; MỌI thao tác nhập/sửa điểm BẮT BUỘC đi qua Stored Procedure
--      (sp_upsert_grade / sp_tx_batch_import_grades) để kiểm tra phân công theo lớp, môn & học kỳ
--    - KHÔNG có quyền INSERT/UPDATE/DELETE trực tiếp trên grades, students, subjects, users, audit_logs
GRANT SELECT ON studyhub_hqtcsdl.students TO role_teacher;
GRANT SELECT ON studyhub_hqtcsdl.classes TO role_teacher;
GRANT SELECT ON studyhub_hqtcsdl.subjects TO role_teacher;
GRANT SELECT ON studyhub_hqtcsdl.teachers TO role_teacher;
GRANT SELECT ON studyhub_hqtcsdl.teaching_assignments TO role_teacher;
GRANT SELECT ON studyhub_hqtcsdl.grades TO role_teacher;

GRANT SELECT ON studyhub_hqtcsdl.v_student_overview TO role_teacher;
GRANT SELECT ON studyhub_hqtcsdl.v_subject_statistics TO role_teacher;
GRANT SELECT ON studyhub_hqtcsdl.v_grade_details TO role_teacher;
GRANT SELECT ON studyhub_hqtcsdl.v_student_gpa_ranking TO role_teacher;

GRANT EXECUTE ON FUNCTION  studyhub_hqtcsdl.fn_count_students_in_class TO role_teacher;
GRANT EXECUTE ON FUNCTION  studyhub_hqtcsdl.fn_get_subject_pass_rate TO role_teacher;
GRANT EXECUTE ON FUNCTION  studyhub_hqtcsdl.fn_score_to_letter TO role_teacher;
GRANT EXECUTE ON FUNCTION  studyhub_hqtcsdl.fn_calc_student_gpa TO role_teacher;
GRANT EXECUTE ON FUNCTION  studyhub_hqtcsdl.fn_check_teacher_permission TO role_teacher;

GRANT EXECUTE ON PROCEDURE studyhub_hqtcsdl.sp_search_students TO role_teacher;
GRANT EXECUTE ON PROCEDURE studyhub_hqtcsdl.sp_upsert_grade TO role_teacher;
GRANT EXECUTE ON PROCEDURE studyhub_hqtcsdl.sp_get_class_report TO role_teacher;
GRANT EXECUTE ON PROCEDURE studyhub_hqtcsdl.sp_tx_batch_import_grades TO role_teacher;
GRANT EXECUTE ON PROCEDURE studyhub_hqtcsdl.sp_change_user_password TO role_teacher;

-- 4. Phân quyền chặt chẽ cho role_student (Sinh viên - Nguyên tắc quyền tối thiểu)
--    - KHÔNG được SELECT trên v_grade_details hay v_student_overview (tránh xem dữ liệu SV khác!)
--    - CHỈ được gọi sp_get_student_transcript(user_id) để xem điểm & hồ sơ của chính mình
--    - CHỈ được SELECT v_subject_statistics (thống kê môn học công khai, không chứa PII sinh viên)
--    - KHÔNG được SELECT users, audit_logs, students, grades, teachers; KHÔNG có INSERT/UPDATE/DELETE
GRANT SELECT ON studyhub_hqtcsdl.v_subject_statistics TO role_student;
GRANT EXECUTE ON FUNCTION  studyhub_hqtcsdl.fn_score_to_letter TO role_student;
GRANT EXECUTE ON FUNCTION  studyhub_hqtcsdl.fn_calc_student_gpa TO role_student;
GRANT EXECUTE ON PROCEDURE studyhub_hqtcsdl.sp_get_student_transcript TO role_student;
GRANT EXECUTE ON PROCEDURE studyhub_hqtcsdl.sp_change_user_password TO role_student;

-- 5. Tạo 3 tài khoản MySQL/MariaDB tương ứng và gán Role mặc định
CREATE USER IF NOT EXISTS 'db_admin'@'localhost'   IDENTIFIED BY 'Admin@123';
CREATE USER IF NOT EXISTS 'db_teacher'@'localhost' IDENTIFIED BY 'Teacher@123';
CREATE USER IF NOT EXISTS 'db_student'@'localhost' IDENTIFIED BY 'Student@123';

GRANT role_admin   TO 'db_admin'@'localhost';
GRANT role_teacher TO 'db_teacher'@'localhost';
GRANT role_student TO 'db_student'@'localhost';

-- Cú pháp MariaDB 10.4 (XAMPP): SET DEFAULT ROLE <role> FOR <user>
-- (Nếu chạy trên MySQL 8.0 gốc, đổi từ khóa FOR thành TO)
SET DEFAULT ROLE role_admin   FOR 'db_admin'@'localhost';
SET DEFAULT ROLE role_teacher FOR 'db_teacher'@'localhost';
SET DEFAULT ROLE role_student FOR 'db_student'@'localhost';

FLUSH PRIVILEGES;
