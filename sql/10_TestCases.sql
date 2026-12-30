-- Chạy bằng scripts/test_sql.ps1. Cả bộ kiểm thử nằm trong một batch để chặn nhầm CSDL.
SET NOCOUNT ON;
IF LEFT(DB_NAME(),14) <> 'StudyHub_Test_' OR LEN(DB_NAME()) <> 46
    THROW 51100, N'Chỉ chạy trên CSDL kiểm thử tạm.', 1;

SET XACT_ABORT OFF;
DECLARE @k25 INT=(SELECT id FROM dbo.semesters WHERE semester_code='2025-1'),
        @k30 INT=(SELECT id FROM dbo.semesters WHERE semester_code='2030-1');
EXEC dbo.sp_create_semester 2030,3;
IF (SELECT COUNT(*) FROM dbo.semesters k JOIN dbo.academic_years y ON y.id=k.academic_year_id
    WHERE y.year_code='2030-2031' AND k.term_no IN (1,3))<>2 THROW 51170,'Year grouping failed.',1;
BEGIN TRY
    EXEC dbo.sp_create_semester 2030,3;
    THROW 51171,'Duplicate semester accepted.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50069 THROW;
END CATCH;
BEGIN TRY
    EXEC dbo.sp_create_semester 2030,4;
    THROW 51172,'Term 4 accepted.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50068 THROW;
END CATCH;
PRINT 'PASS academic year, summer term, invalid and duplicate terms';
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
INSERT dbo.subjects(code,name,credits) VALUES('TEST-EMPTY',N'Môn trống',3);
DECLARE @empty INT=SCOPE_IDENTITY();
INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity) VALUES('TEST-10',@empty,@k30,5);
DECLARE @hp INT=SCOPE_IDENTITY();
EXEC dbo.sp_assign_teacher_subject 1,@empty,@hp,'2030-1';
BEGIN TRY
    EXEC dbo.sp_assign_teacher_subject 1,@empty,@hp,'2030-1';
    THROW 51106, 'Duplicate assignment accepted.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50010 THROW;
END CATCH;
EXEC dbo.sp_tx_delete_subject_safe @empty,N'test';
IF EXISTS (SELECT 1 FROM dbo.subjects WHERE id=@empty) OR EXISTS (SELECT 1 FROM dbo.v_section_assignments WHERE subject_id=@empty)
    THROW 51107, 'Delete subject failed.', 1;
DECLARE @assignments INT=(SELECT COUNT(*) FROM dbo.v_section_assignments WHERE subject_id=1);
BEGIN TRY
    EXEC dbo.sp_tx_delete_subject_safe 1,N'test';
    THROW 51108, 'sp_tx_delete_subject_safe failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50020 THROW;
END CATCH;
-- Thử trực tiếp, không đi qua kiểm tra sớm của sp_tx_delete_subject_safe.
BEGIN TRY
    DELETE dbo.subjects WHERE id = 1;
    THROW 51146, 'trg_subjects_before_delete failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50020 OR ISNULL(PARSENAME(ERROR_PROCEDURE(),1),'')<>'trg_subjects_before_delete' THROW;
END CATCH;
PRINT 'PASS TV2 - direct DELETE blocked by trg_subjects_before_delete';
IF @assignments<>(SELECT COUNT(*) FROM dbo.v_section_assignments WHERE subject_id=1)
    THROW 51109, 'Subject rollback failed.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.v_subject_statistics WHERE id=1 AND grade_count>0 AND pass_rate=dbo.fn_get_subject_pass_rate(1))
    THROW 51110, 'Pass rate failed.', 1;
PRINT 'PASS TV2 - assignments, pass rate, delete and rollback';

-- TV3. Thay đổi điểm hợp lệ và hủy cả mẻ nếu dòng thứ hai sai.
SELECT @hp=section_id FROM dbo.v_roster WHERE student_id=1 AND subject_id=1 AND semester='2025-1';
IF dbo.fn_check_teacher_permission(1,1,@hp,'2025-1')<>1 OR dbo.fn_check_teacher_permission(1,1,@hp,'2030-1')<>0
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
   NOT EXISTS (SELECT 1 FROM dbo.v_visible_grades WHERE student_id=1 AND subject_id=1 AND semester='2025-1' AND score=8.75)
    THROW 51115, 'Grade or audit rollback failed.', 1;
BEGIN TRY
    UPDATE dbo.grades SET score=11 WHERE id=(SELECT id FROM dbo.v_visible_grades WHERE student_id=1 AND subject_id=1 AND semester='2025-1');
    THROW 51116, 'Out-of-range score accepted.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50021 THROW;
END CATCH;
PRINT 'PASS TV3 - scores, grade audit and batch rollback';

-- Không truyền lớp trên SSMS: từng dòng phải dùng đúng lớp học phần của sinh viên.
INSERT dbo.subjects(code,name,credits) VALUES('TEST-MIX',N'Kiểm thử nhập liên lớp',3);
DECLARE @mixedSubject INT=SCOPE_IDENTITY(), @first INT, @second INT;
INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity) VALUES('MIX-A',@mixedSubject,@k25,4);
SET @first=SCOPE_IDENTITY();
INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity) VALUES('MIX-B',@mixedSubject,@k25,4);
SET @second=SCOPE_IDENTITY();
EXEC dbo.sp_change_roster @first,1;
EXEC dbo.sp_change_roster @second,2;
EXEC dbo.sp_tx_batch_import_grades @mixedSubject,'2025-1',N'SV001:7.25;SV002:9.5';
IF NOT EXISTS (SELECT 1 FROM dbo.v_grade_details WHERE student_id=1 AND section_id=@first AND score=7.25)
   OR NOT EXISTS (SELECT 1 FROM dbo.v_grade_details WHERE student_id=2 AND section_id=@second AND score=9.5)
    THROW 51147, 'Cross-section batch failed without an explicit section.', 1;
-- Nếu chọn một lớp cụ thể, dòng sai lớp phải hủy cả lượt nhập.
BEGIN TRY
    EXEC dbo.sp_tx_batch_import_grades @mixedSubject,'2025-1',N'SV001:4;SV002:5',@p_section_id=@first;
    THROW 51148, 'Explicit section accepted a different section.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50012 THROW;
END CATCH;
IF NOT EXISTS (SELECT 1 FROM dbo.v_grade_details WHERE student_id=1 AND section_id=@first AND score=7.25)
    THROW 51149, 'Cross-section error did not roll back the first row.', 1;
PRINT 'PASS batch import - infer section per student, enforce explicit section and rollback';

-- Dùng lớp trống để lệnh xóa được kiểm tra bởi trigger, không vướng khóa ngoại.
INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity)
VALUES ('LOCK-EMPTY',@mixedSubject,@k25,5),('OPEN-EMPTY',@mixedSubject,@k30,5);
DECLARE @lockedSection INT=(SELECT id FROM dbo.course_sections WHERE section_code='LOCK-EMPTY'),
        @openSection INT=(SELECT id FROM dbo.course_sections WHERE section_code='OPEN-EMPTY');
EXEC dbo.sp_assign_teacher_subject 1,@mixedSubject,@first,'2025-1';
BEGIN TRY
    INSERT dbo.enrollments(section_id,student_id) VALUES(@first,3),(@second,3);
    THROW 51173,'Duplicate cross-section enrollment accepted.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50063 THROW;
END CATCH;
IF EXISTS (SELECT 1 FROM dbo.enrollments WHERE section_id IN (@first,@second) AND student_id=3)
    THROW 51174,'Partial enrollment.',1;
EXEC dbo.sp_change_roster @first,3;
DECLARE @noGrade INT=(SELECT id FROM dbo.enrollments WHERE section_id=@first AND student_id=3),
        @graded INT=(SELECT id FROM dbo.enrollments WHERE section_id=@first AND student_id=1);
BEGIN TRY
    INSERT dbo.grades(enrollment_id,score) VALUES(@graded,7);
    THROW 51176,'A second grade for the same enrollment was accepted.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() NOT IN (2601,2627) THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.grades SET enrollment_id=@noGrade WHERE enrollment_id=@graded;
    THROW 51177,'Grade was transferred to another student.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50070 THROW;
END CATCH;
BEGIN TRY
    EXEC dbo.sp_change_roster @first,1,1;
    THROW 51178,'Withdrawal of graded enrollment was accepted.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50061 THROW;
END CATCH;
IF NOT EXISTS (SELECT 1 FROM dbo.grades WHERE enrollment_id=@graded AND score=7.25)
    OR EXISTS (SELECT 1 FROM dbo.grades WHERE enrollment_id=@noGrade)
    THROW 51179,'Enrollment or score changed after rejected writes.',1;
PRINT 'PASS one grade per enrollment, no reassignment and no graded withdrawal';
BEGIN TRY
    UPDATE dbo.course_sections SET semester_id=@k30 WHERE id=@first;
    THROW 51175,'Reassignment of a populated course accepted.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50071 THROW;
END CATCH;
PRINT 'PASS multi-row roster, subject/term isolation';

-- TV4. Dùng tài khoản ứng dụng thật để kiểm tra quyền chốt qua thủ tục.
IF NOT EXISTS (SELECT 1 FROM dbo.v_student_gpa_ranking WHERE student_id=1 AND gpa=dbo.fn_calc_student_gpa(1))
    THROW 51117, 'Ranking failed.', 1;
EXEC dbo.sp_get_class_report 1,'2025-1';
EXECUTE AS USER='user_admin';
EXEC dbo.sp_tx_lock_semester_grades '2025-1',N'test';
REVERT;
IF EXISTS (SELECT 1 FROM dbo.v_visible_grades WHERE semester='2025-1' AND status<>'locked')
    OR NOT EXISTS (SELECT 1 FROM dbo.semesters WHERE semester_code='2025-1' AND status='locked' AND locked_at IS NOT NULL)
    THROW 51118, 'Semester lock failed.', 1;
-- Kiểm tra DML trực tiếp bằng user của giáo vụ, không gọi qua PHP hay thủ tục.
EXECUTE AS USER='user_admin';
BEGIN TRY
    INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity) VALUES ('LOCK-NEW',@mixedSubject,@k25,5);
    THROW 51160, 'Semester guard failed: INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity).', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50066 THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.course_sections SET semester_id=@k30 WHERE id=@lockedSection;
    THROW 51161, 'Semester guard failed: UPDATE dbo.course_sections.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50066 THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.course_sections SET semester_id=@k25 WHERE id=@openSection;
    THROW 51162, 'Semester guard failed: UPDATE dbo.course_sections.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50066 THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.course_sections SET capacity=6 WHERE id IN (@openSection,@lockedSection);
    THROW 51163, 'Semester guard failed: UPDATE dbo.course_sections.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50066 THROW;
END CATCH;
BEGIN TRY
    DELETE dbo.course_sections WHERE id=@lockedSection;
    THROW 51164, 'Semester guard failed: DELETE dbo.course_sections.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50066 THROW;
END CATCH;
BEGIN TRY
    INSERT dbo.teaching_assignments(teacher_id,section_id) VALUES (2,@first);
    THROW 51165, 'Semester guard failed: INSERT dbo.teaching_assignments(teacher_id,section_id).', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50067 THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.teaching_assignments SET section_id=@openSection WHERE section_id=@first;
    THROW 51166, 'Semester guard failed: UPDATE dbo.teaching_assignments.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50067 THROW;
END CATCH;
BEGIN TRY
    DELETE dbo.teaching_assignments WHERE section_id=@first;
    THROW 51167, 'Semester guard failed: DELETE dbo.teaching_assignments.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50067 THROW;
END CATCH;
REVERT;
IF NOT EXISTS (SELECT 1 FROM dbo.course_sections WHERE id=@openSection AND capacity=5)
    THROW 51168, 'Mixed update changed the open row.', 1;
PRINT 'PASS user_admin - locked sections and assignments, direct DML and mixed updates';

INSERT dbo.course_sections(section_code,subject_id,semester_id,capacity) VALUES('TEST-01',1,@k30,5);
SET @hp=SCOPE_IDENTITY();
EXEC dbo.sp_change_roster @hp,1;
EXEC dbo.sp_upsert_grade 1,1,'2030-1',6,'admin',NULL;
BEGIN TRY
    INSERT dbo.grades(enrollment_id,score) VALUES(@noGrade,7);
    THROW 51121, 'Lock test 1 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() NOT IN (50053,547) THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.grades SET score=8,status='open' WHERE id IN (SELECT id FROM dbo.v_visible_grades WHERE semester='2025-1');
    THROW 51122, 'Lock test 2 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50022 THROW;
END CATCH;
BEGIN TRY
    DELETE dbo.grades WHERE id IN (SELECT id FROM dbo.v_visible_grades WHERE semester='2025-1');
    THROW 51123, 'Lock test 3 failed.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() NOT IN (50053,547) THROW;
END CATCH;
BEGIN TRY
    UPDATE dbo.grades SET enrollment_id=@noGrade WHERE id=(SELECT TOP 1 id FROM dbo.v_visible_grades WHERE semester='2030-1');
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
    IF ERROR_NUMBER() NOT IN (50053,547) THROW;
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
    EXEC dbo.sp_change_roster @hp,2;
    UPDATE dbo.grades SET enrollment_id=(SELECT id FROM dbo.enrollments WHERE section_id=@hp AND student_id=2)
    WHERE id=(SELECT TOP 1 id FROM dbo.v_visible_grades WHERE semester='2025-1');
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
-- Xóa rồi tạo lại cùng email không được gắn tài khoản mới vào nhật ký cũ.
BEGIN TRANSACTION;
INSERT dbo.users(fullname,email,password,role) VALUES(N'Người cũ',N'log-reuse@example.test',N'test','student');
DECLARE @oldUser INT=SCOPE_IDENTITY(), @logId INT;
INSERT dbo.audit_logs(table_name,action,user_id,changed_by)
VALUES('users','TEST_ACTOR',@oldUser,N'log-reuse@example.test');
SET @logId=SCOPE_IDENTITY();
UPDATE dbo.users SET email=N'log-changed@example.test' WHERE id=@oldUser;
IF NOT EXISTS(SELECT 1 FROM dbo.v_audit_log_report WHERE id=@logId AND user_id=@oldUser AND actor_name=N'Người cũ')
    THROW 51180,'Actor lookup must use the user ID.',1;
DELETE dbo.users WHERE id=@oldUser;
INSERT dbo.users(fullname,email,password,role) VALUES(N'Người mới',N'log-reuse@example.test',N'test','student');
IF NOT EXISTS(SELECT 1 FROM dbo.v_audit_log_report WHERE id=@logId AND user_id IS NULL
              AND actor_name=N'log-reuse@example.test' AND actor_role='unlinked')
    THROW 51181,'Deleted actor history was lost or reassigned.',1;
ROLLBACK;
IF EXISTS(SELECT 1 FROM dbo.audit_logs WHERE changed_by=N'studyhub-seed' AND user_id IS NOT NULL)
    OR NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE action='INIT' AND user_id=1)
    THROW 51182,'Audit seed or migration failed.',1;
PRINT 'PASS audit FK, preserved history after delete, email reuse and system logs';
PRINT 'PASS StudyHub SQL suite';
