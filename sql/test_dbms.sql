-- ============================================================================
-- BỘ KỊCH BẢN KIỂM THỬ TOÀN DIỆN 27 ĐỐI TƯỢNG CSDL & RBAC (studyhub_hqtcsdl)
-- Bao gồm đủ: 5 Functions, 5 Views, 5 Stored Procedures, 7 Triggers,
--             5 Transactions (COMMIT + ROLLBACK), và Kiểm thử Phân quyền RBAC.
-- Chạy sau khi import database.sql
-- ============================================================================
USE studyhub_hqtcsdl;

-- ============================================================================
-- PHẦN 1: KIỂM THỬ 5 FUNCTIONS (TV1 -> TV5)
-- ============================================================================
SELECT fn_count_students_in_class(1)               AS tv1_si_so_lop_1;
SELECT fn_get_subject_pass_rate(4)                 AS tv2_ty_le_qua_mon_4;
SELECT fn_score_to_letter(8.75)                    AS tv3_diem_chu_875,
       fn_score_to_letter(3.50)                    AS tv3_diem_chu_350;
SELECT fn_calc_student_gpa(1)                      AS tv4_gpa_sv1;
SELECT fn_check_teacher_permission(1, 2, 1, '2025-1') AS tv5_gv1_day_mh2_lop1_hk2025_1,
       fn_check_teacher_permission(1, 2, 1, '2026-1') AS tv5_gv1_khong_day_hk2026_1,
       fn_check_teacher_permission(1, 4, 2, '2025-1') AS tv5_gv1_khong_day_mh4_lop2;

-- ============================================================================
-- PHẦN 2: KIỂM THỬ 5 VIEWS (TV1 -> TV5)
-- ============================================================================
SELECT * FROM v_student_overview;     -- TV1
SELECT * FROM v_subject_statistics;   -- TV2
SELECT * FROM v_grade_details;        -- TV3
SELECT * FROM v_student_gpa_ranking;  -- TV4
SELECT * FROM v_audit_log_report;     -- TV5

-- ============================================================================
-- PHẦN 3: KIỂM THỬ 5 STORED PROCEDURES NGHIỆP VỤ (TV1 -> TV5)
-- ============================================================================
-- [TV1] Tìm kiếm & lọc sinh viên
CALL sp_search_students('An', 0);
CALL sp_search_students('', 1);

-- [TV2] Phân công giảng viên dạy môn/lớp/học kỳ (lần 1 thành công, lần 2 trùng -> báo lỗi)
CALL sp_assign_teacher_subject(2, 5, 3, '2025-1');
-- CALL sp_assign_teacher_subject(2, 5, 3, '2025-1'); -- Kỳ vọng lỗi: Phân công đã tồn tại!

-- [TV3] Thêm / cập nhật điểm có kiểm tra phân công GV theo học kỳ
CALL sp_upsert_grade(1, 1, '2025-1', 8.75, 'teacher', 1); -- GV1 dạy MH1 lớp CNTT01 (SV1) -> OK
-- CALL sp_upsert_grade(3, 1, '2025-1', 8.00, 'teacher', 1); -- GV1 KHÔNG dạy lớp CNTT02 -> BỊ CHẶN!

-- [TV4] Báo cáo tổng hợp theo lớp & học kỳ
CALL sp_get_class_report(0, '2025-1');

-- [TV5] Lấy bảng điểm & hồ sơ cá nhân của đúng SV đang đăng nhập (user_id = 4 -> SV001)
CALL sp_get_student_transcript(4);

-- ============================================================================
-- PHẦN 4: KIỂM THỬ 7 TRIGGERS (TV1 -> TV5)
-- ============================================================================
-- [TV1 - Triggers 1, 2, 3]: trg_students_after_insert / update / delete
--   Kiểm tra sĩ số lớp 1 trước và sau khi thêm/chuyển/xóa 1 SV thử nghiệm:
SELECT id, class_code, current_students FROM classes WHERE id IN (1, 2);
INSERT INTO students (student_code, full_name, email, class_id, class_name, gender)
VALUES ('SV_TMP', 'Sinh viên Test Trigger', 'sv_tmp@studyhub.edu.vn', 1, 'CNTT01', 'Nam');
SELECT id, class_code, current_students FROM classes WHERE id IN (1, 2); -- Lớp 1 tăng +1
UPDATE students SET class_id = 2, class_name = 'CNTT02' WHERE student_code = 'SV_TMP';
SELECT id, class_code, current_students FROM classes WHERE id IN (1, 2); -- Lớp 1 giảm -1, Lớp 2 tăng +1
DELETE FROM students WHERE student_code = 'SV_TMP';
SELECT id, class_code, current_students FROM classes WHERE id IN (1, 2); -- Lớp 2 giảm -1 (trở về ban đầu)

-- [TV2 - Trigger 4]: trg_subjects_before_delete
--   Bỏ comment dòng dưới để demo chặn xóa môn học MH01 (id=1) đã có điểm:
-- DELETE FROM subjects WHERE id = 1; -- Kỳ vọng lỗi: Không thể xóa môn học vì đã có điểm!

-- [TV4 - Trigger 6]: trg_grades_after_update_log
--   Cập nhật điểm SV1 môn 1 -> tự động sinh dòng log trong audit_logs:
SET @app_current_user = 'admin@studyhub.edu.vn';
UPDATE grades SET score = 8.80 WHERE student_id = 1 AND subject_id = 1 AND semester = '2025-1';
SELECT * FROM v_audit_log_report LIMIT 3;

-- [TV3 - Trigger 5]: trg_grades_before_update
--   Bỏ comment 2 dòng dưới để demo điểm đã khóa (locked) không thể sửa, hoặc điểm > 10 bị chặn:
-- UPDATE grades SET score = 11.00 WHERE student_id = 1 AND subject_id = 1; -- Kỳ vọng lỗi 0-10
-- UPDATE grades SET status = 'locked' WHERE student_id = 1 AND subject_id = 1;
-- UPDATE grades SET score = 9.50 WHERE student_id = 1 AND subject_id = 1;  -- Kỳ vọng lỗi: đã bị khóa!

-- [TV5 - Trigger 7]: trg_users_before_delete
--   Bỏ comment dòng dưới để demo chặn xóa tài khoản Admin cuối cùng (id=1):
-- DELETE FROM users WHERE id = 1; -- Kỳ vọng lỗi: Không thể xóa tài khoản Admin cuối cùng!

-- ============================================================================
-- PHẦN 5: KIỂM THỬ 5 TRANSACTIONS ACID (COMMIT & ROLLBACK)
-- ============================================================================
-- [TV1 - TX1]: Chuyển lớp SV004 từ CNTT02 (2) sang HTTT01 (3) -> COMMIT + tự cập nhật sĩ số + ghi log
CALL sp_tx_transfer_student_class(4, 3, 'admin@studyhub.edu.vn');
CALL sp_tx_transfer_student_class(4, 2, 'admin@studyhub.edu.vn'); -- Chuyển lại lớp cũ

-- [TV2 - TX2]: Xóa môn học an toàn
--   Môn MH05 (id=5) chưa có điểm -> COMMIT xóa sạch + ghi audit_logs;
--   Môn MH01 (id=1) đã có điểm -> Trigger chặn -> ROLLBACK toàn bộ kể cả phân công!
-- CALL sp_tx_delete_subject_safe(1, 'admin@studyhub.edu.vn'); -- Kỳ vọng ROLLBACK

-- [TV3 - TX3]: Nhập điểm hàng loạt (kiểm tra quyền GV theo học kỳ + ROLLBACK nếu 1 dòng lỗi)
--   1) Admin nhập hợp lệ -> COMMIT:
CALL sp_tx_batch_import_grades(5, '2025-1', 'SV001:8.5;SV002:9.0', 'admin@studyhub.edu.vn', 'admin', NULL);
--   2) Dòng 2 sai mã SV999 -> ROLLBACK toàn bộ mẻ:
-- CALL sp_tx_batch_import_grades(5, '2025-1', 'SV001:9.5;SV999:9.0', 'admin@studyhub.edu.vn', 'admin', NULL);
--   3) Giảng viên GV1 nhập cho SV003 (lớp CNTT02 không được phân công) -> ROLLBACK toàn bộ:
-- CALL sp_tx_batch_import_grades(1, '2025-1', 'SV001:8.5;SV003:7.0', 'gv.minh@studyhub.edu.vn', 'teacher', 1);

-- [TV4 - TX4]: Chốt & khóa toàn bộ điểm học kỳ -> COMMIT + ghi audit_logs
-- CALL sp_tx_lock_semester_grades('2025-1', 'admin@studyhub.edu.vn');

-- [TV5 - TX5]: Đăng ký sinh viên mới kèm tạo tài khoản đăng nhập (users + students + audit_logs)
-- CALL sp_tx_register_student_with_account('SV006', 'Ngô Minh Quân', 'quan@studyhub.edu.vn', '$2y$10$hFsP3WGnPg65bR4zcaguL.o/0X./c4SZYM5C19E96zzeNc.F.5qmm', '0956789012', 1, '2004-05-12', 'Nam', 'admin@studyhub.edu.vn');

-- ============================================================================
-- PHẦN 6: KIỂM THỬ PHÂN QUYỀN RBAC TẦNG HQTCSDL (Chạy bằng từng tài khoản DB)
-- ============================================================================
-- 1) Tài khoản Sinh viên (mysql -u db_student -pStudent@123 studyhub_hqtcsdl):
--    SET @app_current_user = 'an@studyhub.edu.vn';
--    CALL sp_get_student_transcript(4);  --> THÀNH CÔNG (khớp email SV001)
--    CALL sp_get_student_transcript(5);  --> BỊ CHẶN (không xem được bảng điểm SV002!)
--    CALL sp_change_user_password(5, 'x', 'an@studyhub.edu.vn'); --> BỊ CHẶN (không đổi được mật khẩu người khác!)
--    SELECT * FROM v_subject_statistics; --> THÀNH CÔNG (thống kê môn công khai)
--    SELECT * FROM v_grade_details;      --> BỊ CHẶN (SELECT command denied)
--    SELECT * FROM v_student_overview;   --> BỊ CHẶN (SELECT command denied)
--    SELECT * FROM users;                --> BỊ CHẶN (SELECT command denied)
--    DELETE FROM grades WHERE id = 1;    --> BỊ CHẶN (DELETE command denied)
--
-- 2) Tài khoản Giảng viên (mysql -u db_teacher -pTeacher@123 studyhub_hqtcsdl):
--    SELECT * FROM students;             --> THÀNH CÔNG
--    CALL sp_get_class_report(0,'2025-1'); --> THÀNH CÔNG
--    CALL sp_upsert_grade(1, 1, '2025-1', 8.75, 'teacher', 1); --> THÀNH CÔNG (qua SP có kiểm tra phân công)
--    INSERT INTO grades (student_id, subject_id, semester, score) VALUES (1,5,'2025-1',9); --> BỊ CHẶN (INSERT command denied!)
--    UPDATE grades SET score = 10 WHERE id = 1; --> BỊ CHẶN (UPDATE command denied!)
--    SELECT * FROM users;                --> BỊ CHẶN (SELECT command denied)
--    SELECT * FROM audit_logs;           --> BỊ CHẶN (SELECT command denied)
--    DELETE FROM students WHERE id = 1;  --> BỊ CHẶN (DELETE command denied)
--    DELETE FROM grades WHERE id = 1;    --> BỊ CHẶN (DELETE command denied)
