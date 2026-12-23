-- Chạy bằng scripts/test_sql.ps1. Cả bộ kiểm thử nằm trong một batch để chặn nhầm CSDL.
SET NOCOUNT ON;
IF LEFT(DB_NAME(),14) <> 'StudyHub_Test_' OR LEN(DB_NAME()) <> 46
    THROW 51100, N'Chỉ chạy trên CSDL kiểm thử tạm.', 1;

SET XACT_ABORT OFF;
-- TV1, TV5. Hồ sơ, sĩ số, nghiệp vụ đăng ký, chuyển lớp và xóa sinh viên.
DECLARE @n INT = dbo.fn_count_students_in_class(1), @id INT, @uid INT;
EXEC dbo.sp_tx_register_student_with_account 'SVTEST',N'Sinh viên kiểm thử',N'svtest@example.test',N'test_hash',NULL,1;
SELECT @id=id, @uid=user_id FROM dbo.v_student_overview WHERE student_code='SVTEST';
IF @id IS NULL OR @uid IS NULL OR (SELECT current_students FROM dbo.classes WHERE id=1)<>@n+1
    THROW 51101, 'Register or trg_students_after_insert failed.', 1;
EXEC dbo.sp_search_students N'SVTEST',1;
EXEC dbo.sp_tx_transfer_student_class @id,2,N'test';
IF NOT EXISTS (SELECT 1 FROM dbo.students WHERE id=@id AND class_id=2)
    THROW 51102, 'Transfer failed.', 1;
DELETE dbo.students WHERE id=@id;
IF EXISTS (SELECT 1 FROM dbo.classes WHERE current_students<>dbo.fn_count_students_in_class(id))
    THROW 51103, 'trg_students_after_update or trg_students_after_delete failed.', 1;
BEGIN TRY
    EXEC dbo.sp_tx_register_student_with_account 'SV001',N'Test',N'rollback@example.test',N'hash',NULL,1;
    THROW 51104, 'Duplicate student accepted.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() NOT IN (2627,2601) THROW;
END CATCH;
IF EXISTS (SELECT 1 FROM dbo.users WHERE email=N'rollback@example.test')
    THROW 51105, 'Registration rollback failed.', 1;
PRINT 'PASS TV1 - student lifecycle, counters, registration rollback';

-- TV2. Phân công, kiểm tra trùng, bảo toàn phân công khi môn đã có điểm.
EXEC dbo.sp_assign_teacher_subject 1,10,1,'2030-1';
BEGIN TRY
    EXEC dbo.sp_assign_teacher_subject 1,10,1,'2030-1';
    THROW 51106, 'Duplicate assignment accepted.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50010 THROW;
END CATCH;
EXEC dbo.sp_tx_delete_subject_safe 10,N'test';
IF EXISTS (SELECT 1 FROM dbo.subjects WHERE id=10) OR EXISTS (SELECT 1 FROM dbo.teaching_assignments WHERE subject_id=10)
    THROW 51107, 'Delete subject failed.', 1;
DECLARE @assignments INT=(SELECT COUNT(*) FROM dbo.teaching_assignments WHERE subject_id=1);
BEGIN TRY
    EXEC dbo.sp_tx_delete_subject_safe 1,N'test';
    THROW 51108, 'trg_subjects_before_delete failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50020 THROW;
END CATCH;
IF @assignments<>(SELECT COUNT(*) FROM dbo.teaching_assignments WHERE subject_id=1)
    THROW 51109, 'Subject rollback failed.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.v_subject_statistics WHERE id=1 AND grade_count>0 AND pass_rate=dbo.fn_get_subject_pass_rate(1))
    THROW 51110, 'Pass rate failed.', 1;
PRINT 'PASS TV2 - assignments, pass rate, delete and rollback';

-- TV3. Thay đổi điểm hợp lệ và hủy cả mẻ nếu dòng thứ hai sai.
IF dbo.fn_check_teacher_permission(1,1,1,'2025-1')<>1 OR dbo.fn_check_teacher_permission(1,1,1,'2030-1')<>0
    THROW 51111, 'Assignment scope failed.', 1;
EXEC dbo.sp_upsert_grade 1,1,'2025-1',8.75,'teacher',1;
IF NOT EXISTS (SELECT 1 FROM dbo.v_grade_details WHERE student_id=1 AND subject_id=1 AND semester='2025-1'
    AND score=8.75 AND letter_grade='A' AND dbo.fn_score_to_letter(3.99)='F')
    THROW 51112, 'Grade conversion failed.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.v_audit_log_report WHERE action='UPDATE_GRADE' AND new_value LIKE '%8.75%')
    THROW 51113, 'trg_grades_after_update_log failed.', 1;
DECLARE @logs INT=(SELECT COUNT(*) FROM dbo.audit_logs);
BEGIN TRY
    EXEC dbo.sp_tx_batch_import_grades 1,'2025-1',N'SV001:3.5;NO_STUDENT:8',N'test','teacher',1;
    THROW 51114, 'Invalid batch accepted.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50039 THROW;
END CATCH;
IF (SELECT COUNT(*) FROM dbo.audit_logs)<>@logs OR
   NOT EXISTS (SELECT 1 FROM dbo.grades WHERE student_id=1 AND subject_id=1 AND semester='2025-1' AND score=8.75)
    THROW 51115, 'Grade or audit rollback failed.', 1;
BEGIN TRY
    UPDATE dbo.grades SET score=11 WHERE student_id=1 AND subject_id=1 AND semester='2025-1';
    THROW 51116, 'Out-of-range score accepted.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50021 THROW;
END CATCH;
PRINT 'PASS TV3 - scores, grade audit and batch rollback';

-- TV4. Dùng tài khoản ứng dụng thật để kiểm tra quyền chốt qua thủ tục.
IF NOT EXISTS (SELECT 1 FROM dbo.v_student_gpa_ranking WHERE student_id=1 AND gpa=dbo.fn_calc_student_gpa(1))
    THROW 51117, 'Ranking failed.', 1;
EXEC dbo.sp_get_class_report 1,'2025-1';
EXECUTE AS USER='user_admin';
EXEC dbo.sp_tx_lock_semester_grades '2025-1',N'test';
REVERT;
IF EXISTS (SELECT 1 FROM dbo.grades WHERE semester='2025-1' AND status<>'locked')
    OR NOT EXISTS (SELECT 1 FROM dbo.semesters WHERE semester_code='2025-1' AND status='locked' AND locked_at IS NOT NULL)
    THROW 51118, 'Semester lock failed.', 1;
EXEC dbo.sp_upsert_grade 1,1,'2030-1',6,'admin',NULL;
BEGIN TRY
    INSERT dbo.grades(student_id,subject_id,semester,score) VALUES(1,20,'2025-1',7);
    THROW 51121, 'Lock test 1 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50053 THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.grades SET score=8,status='open' WHERE semester='2025-1';
    THROW 51122, 'Lock test 2 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50022 THROW;
END CATCH;
BEGIN TRY
    DELETE dbo.grades WHERE semester='2025-1';
    THROW 51123, 'Lock test 3 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50053 THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.grades SET semester='2025-1' WHERE semester='2030-1';
    THROW 51124, 'Lock test 4 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50022 THROW;
END CATCH;
BEGIN TRY
    DELETE dbo.students WHERE id=1;
    THROW 51125, 'Lock test 5 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50053 THROW;
END CATCH;
BEGIN TRY
    EXEC dbo.sp_tx_batch_import_grades 1,'2025-1',N'SV001:8',N'test','admin';
    THROW 51126, 'Lock test 6 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50051 THROW;
END CATCH;
BEGIN TRY
    EXEC dbo.sp_assign_teacher_subject 1,20,1,'2025-1';
    THROW 51127, 'Lock test 7 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50051 THROW;
END CATCH;
BEGIN TRY
    EXEC dbo.sp_upsert_grade 1,20,'2025-1',8,'admin';
    THROW 51128, 'Lock test 8 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50051 THROW;
END CATCH;
BEGIN TRY
    EXEC dbo.sp_tx_lock_semester_grades '2025-1';
    THROW 51129, 'Lock test 9 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50051 THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.grades SET semester='2030-1' WHERE semester='2025-1';
    THROW 51130, 'Lock test 10 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50022 THROW;
END CATCH;

PRINT 'PASS TV4 - GPA, class report, semester lock and 10 negative cases';

-- TV5. Phiên user_auth đã được thử qua PHP. Thử tiếp khi chưa có phiên.
BEGIN TRY
    DELETE dbo.users WHERE role='admin';
    THROW 51140, 'trg_users_before_delete failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50023 THROW;
END CATCH;
EXECUTE AS USER='user_student';
BEGIN TRY
    EXEC dbo.sp_get_student_transcript 4;
    THROW 51141, 'Transcript without session.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50015 THROW;
END CATCH;
BEGIN TRY
    EXEC dbo.sp_change_user_password 4,N'fake',N'an@studyhub.edu.vn';
    THROW 51142, 'Password change without session.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50017 THROW;
END CATCH;
REVERT;
EXECUTE AS USER='user_teacher';
IF EXISTS (SELECT 1 FROM dbo.v_grade_details) OR EXISTS (SELECT 1 FROM dbo.v_student_overview)
    THROW 51143, 'Rows visible without a session.', 1;
BEGIN TRY
    EXEC dbo.sp_upsert_grade 1,1,'2030-1',9,'admin';
    THROW 51144, 'Role impersonation accepted.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50052 THROW;
END CATCH;
REVERT;
IF EXISTS (SELECT 1 FROM dbo.app_sessions) THROW 51145, 'Session cleanup failed.', 1;
PRINT 'PASS TV5 - own transcript, password, session and last admin';
PRINT 'PASS StudyHub SQL suite';
