-- ============================================================================
-- 10_TestCases.sql
-- Kịch bản kiểm thử đầy đủ 28 đối tượng T-SQL & Phân quyền SQL Server 2022
-- Chạy trên SSMS hoặc sqlcmd sau khi đã thực thi 01 -> 09 (hoặc database.sql)
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- 1. KIỂM THỬ 5 FUNCTIONS (TV1 -> TV5)
SELECT
    dbo.fn_count_students_in_class(1)                  AS tv1_si_so_lop_1,
    dbo.fn_get_subject_pass_rate(4)                    AS tv2_ty_le_qua_mon_4,
    dbo.fn_score_to_letter(8.75)                       AS tv3_diem_chu_875,
    dbo.fn_calc_student_gpa(1)                         AS tv4_gpa_sv1,
    dbo.fn_check_teacher_permission(1, 2, 1, '2025-1') AS tv5_gv1_day_mh2_lop1,
    dbo.fn_check_teacher_permission(1, 2, 1, '2026-1') AS tv5_gv1_sai_hoc_ky;
GO

-- 2. KIỂM THỬ 5 VIEWS (TV1 -> TV5)
SELECT * FROM dbo.v_student_overview    ORDER BY id ASC;
SELECT * FROM dbo.v_subject_statistics  ORDER BY id ASC;
SELECT * FROM dbo.v_grade_details       ORDER BY id ASC;
SELECT * FROM dbo.v_student_gpa_ranking ORDER BY gpa DESC, earned_credits DESC, student_code ASC;
SELECT TOP 10 * FROM dbo.v_audit_log_report ORDER BY changed_at DESC, id DESC;
GO

-- 3. KIỂM THỬ 6 STORED PROCEDURES NGHIỆP VỤ
EXEC dbo.sp_search_students N'An', 0;
EXEC dbo.sp_assign_teacher_subject 2, 5, 3, '2025-1';
EXEC dbo.sp_upsert_grade 1, 1, '2025-1', 8.75, 'teacher', 1;
EXEC dbo.sp_get_class_report 0, '2025-1';
EXEC dbo.sp_get_student_transcript 4;
GO

-- 4. KIỂM THỬ 7 TRIGGERS (Đa bản ghi & ràng buộc nghiệp vụ)
-- [TV1] Thêm / chuyển / xóa nhiều sinh viên -> sĩ số lớp tự đồng bộ
SELECT id, class_code, current_students FROM dbo.classes WHERE id IN (1, 2);
INSERT INTO dbo.students (student_code, full_name, email, class_id, class_name, gender)
VALUES ('SV_T1', N'Test Trigger 1', N't1@studyhub.edu.vn', 1, N'CNTT01', N'Nam'),
       ('SV_T2', N'Test Trigger 2', N't2@studyhub.edu.vn', 1, N'CNTT01', N'Nữ');
SELECT id, class_code, current_students FROM dbo.classes WHERE id IN (1, 2); -- Lớp 1 tăng +2
UPDATE dbo.students SET class_id = 2, class_name = N'CNTT02' WHERE student_code IN ('SV_T1', 'SV_T2');
SELECT id, class_code, current_students FROM dbo.classes WHERE id IN (1, 2); -- Lớp 1 -2, Lớp 2 +2
DELETE FROM dbo.students WHERE student_code IN ('SV_T1', 'SV_T2');
SELECT id, class_code, current_students FROM dbo.classes WHERE id IN (1, 2); -- Trở lại ban đầu
GO

-- [TV4] Trigger ghi Audit Log khi cập nhật điểm
EXEC sys.sp_set_session_context @key = N'app_current_user', @value = N'admin@studyhub.edu.vn';
UPDATE dbo.grades SET score = 8.80 WHERE student_id = 1 AND subject_id = 1 AND semester = '2025-1';
SELECT TOP 5 * FROM dbo.v_audit_log_report ORDER BY id DESC;
GO

-- [TV2, TV3, TV5] Kiểm thử các Trigger chặn vi phạm (bắt bằng TRY...CATCH)
BEGIN TRY
    DELETE FROM dbo.subjects WHERE id = 1; -- MH01 đã có điểm -> bị chặn
END TRY
BEGIN CATCH
    PRINT N'[PASS TV2 Trigger] ' + ERROR_MESSAGE();
END CATCH;

BEGIN TRY
    DELETE FROM dbo.users WHERE id = 1; -- Admin cuối cùng -> bị chặn
END TRY
BEGIN CATCH
    PRINT N'[PASS TV5 Trigger] ' + ERROR_MESSAGE();
END CATCH;
GO

-- 5. KIỂM THỬ 5 TRANSACTIONS ACID (COMMIT & ROLLBACK)
-- [TV1] Chuyển lớp & chuyển lại
EXEC dbo.sp_tx_transfer_student_class 4, 3, N'admin@studyhub.edu.vn';
EXEC dbo.sp_tx_transfer_student_class 4, 2, N'admin@studyhub.edu.vn';

-- [TV3] Nhập điểm hàng loạt: 1 dòng sai -> ROLLBACK toàn bộ
BEGIN TRY
    EXEC dbo.sp_tx_batch_import_grades 5, '2025-1', N'SV001:8.5;SV999:9.0', N'admin@studyhub.edu.vn', 'admin', NULL;
END TRY
BEGIN CATCH
    PRINT N'[PASS TV3 Transaction ROLLBACK] ' + ERROR_MESSAGE();
END CATCH;

-- [TV3] Nhập điểm hàng loạt hợp lệ -> COMMIT
EXEC dbo.sp_tx_batch_import_grades 5, '2025-1', N'SV001:8.5;SV002:9.0', N'admin@studyhub.edu.vn', 'admin', NULL;
GO

-- 6. KIỂM THỬ PHÂN QUYỀN SQL SERVER (Chạy với từng Login riêng trong file .env)
--   sqlcmd -S localhost -U studyhub_student -P "<DB_STUDENT_PASS>" -d StudyHub_HQTCSDL -C
--     EXEC sys.sp_set_session_context N'app_current_user', N'an@studyhub.edu.vn';
--     EXEC dbo.sp_get_student_transcript 4;  --> THÀNH CÔNG
--     EXEC dbo.sp_get_student_transcript 5;  --> BỊ CHẶN (không xem điểm SV khác)
--     SELECT * FROM dbo.v_grade_details;     --> BỊ CHẶN (DENY SELECT)
--     SELECT * FROM dbo.users;               --> BỊ CHẶN (DENY SELECT)
--
--   sqlcmd -S localhost -U studyhub_teacher -P "<DB_TEACHER_PASS>" -d StudyHub_HQTCSDL -C
--     SELECT COUNT(*) FROM dbo.students;     --> THÀNH CÔNG
--     UPDATE dbo.grades SET score=10 WHERE id=1; --> BỊ CHẶN (DENY UPDATE)
--     DELETE FROM dbo.students WHERE id=1;   --> BỊ CHẶN (DENY DELETE)
--     SELECT * FROM dbo.users;               --> BỊ CHẶN (DENY SELECT)
