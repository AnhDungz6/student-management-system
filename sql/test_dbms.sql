-- ============================================================================
-- SCRIPT KIỂM THỬ 25 ĐỐI TƯỢNG CSDL & MÔ HÌNH PHÂN QUYỀN (HQTCSDL)
-- Chạy sau khi import database.sql
-- ============================================================================
USE testdb;

-- 1. Kiểm thử 5 FUNCTIONS
SELECT fn_count_students_in_class(1) AS tv1_si_so_lop_1;
SELECT fn_get_subject_pass_rate(4)   AS tv2_ty_le_qua_mon_4;
SELECT fn_score_to_letter(8.75)      AS tv3_diem_chu;
SELECT fn_calc_student_gpa(1)        AS tv4_gpa_sv1;
SELECT fn_check_teacher_permission(1, 2, 1) AS tv5_gv1_day_mh2_lop1;

-- 2. Kiểm thử 5 VIEWS
SELECT * FROM v_student_overview;
SELECT * FROM v_subject_statistics;
SELECT * FROM v_grade_details;
SELECT * FROM v_student_gpa_ranking;
SELECT * FROM v_audit_log_report;

-- 3. Kiểm thử 5 STORED PROCEDURES
CALL sp_search_students('An', 0);
CALL sp_get_class_report(0, '2025-1');
CALL sp_get_student_transcript(4); -- user_id = 4 (SV001 - Nguyễn Văn An)

-- 4. Kiểm thử 5 TRANSACTIONS (Ví dụ demo)
-- TV1: Chuyển lớp SV004 từ CNTT02 (id=2) sang HTTT01 (id=3)
-- CALL sp_tx_transfer_student_class(4, 3, 'admin@studyhub.edu.vn');

-- TV3: Nhập điểm hàng loạt (dòng 2 cố tình sai mã SV999 -> ROLLBACK toàn bộ!)
-- CALL sp_tx_batch_import_grades(5, '2025-1', 'SV001:8.5;SV999:9.0', 'admin@studyhub.edu.vn');

-- TV4: Khóa điểm học kỳ 2025-1
-- CALL sp_tx_lock_semester_grades('2025-1', 'admin@studyhub.edu.vn');

-- 5. Kiểm thử PHÂN QUYỀN RBAC (Chạy bằng tài khoản db_student hoặc db_teacher)
-- Đăng nhập bằng: mysql -u db_student -pStudent@123 testdb
--   SELECT * FROM v_grade_details;  --> THÀNH CÔNG
--   SELECT * FROM users;            --> BỊ CHẶN (SELECT command denied)
--   DELETE FROM grades WHERE id=1;  --> BỊ CHẶN (DELETE command denied)
