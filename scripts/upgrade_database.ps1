param([string]$Server = 'localhost', [string]$Database = 'StudyHub_HQTCSDL', [switch]$SkipSecurity)
. "$PSScriptRoot\database_tools.ps1"
if ($Database -cne 'StudyHub_HQTCSDL' -and $Database -cnotmatch '^StudyHub_Test_[a-f0-9]{32}$') {
    throw 'Unexpected database name.'
}
$schema = Get-StudyHubSchema -Database $Database -SkipSecurity:$SkipSecurity
$sql = @"
SET XACT_ABORT ON;
SET NOCOUNT ON;
IF OBJECT_ID('dbo.grades') IS NULL THROW 51000, 'Run setup.bat for a new database.', 1;
SET LOCK_TIMEOUT 15000;
BEGIN TRANSACTION;
SELECT id, user_id, student_code, full_name, email, phone, class_id, date_of_birth, gender
INTO #original_students FROM dbo.students WITH(TABLOCKX,HOLDLOCK);
SELECT id,table_name,action,record_id,old_value,new_value,changed_by,changed_at
INTO #original_audit FROM dbo.audit_logs WITH(TABLOCKX,HOLDLOCK);
CREATE TABLE #original_grades(id INT,student_id INT,subject_id INT,semester VARCHAR(20) COLLATE DATABASE_DEFAULT,
    score DECIMAL(4,2),status VARCHAR(20) COLLATE DATABASE_DEFAULT,updated_at DATETIME2(0));
CREATE TABLE #original_assignments(id INT,teacher_id INT,subject_id INT,semester VARCHAR(20) COLLATE DATABASE_DEFAULT,section_id INT);
CREATE TABLE #original_roster(section_id INT, student_id INT,subject_id INT,semester VARCHAR(20) COLLATE DATABASE_DEFAULT);
IF COL_LENGTH('dbo.grades','enrollment_id') IS NULL
BEGIN
    EXEC(N'INSERT #original_grades SELECT id,student_id,subject_id,semester,score,status,updated_at FROM dbo.grades WITH(TABLOCKX,HOLDLOCK)');
    IF OBJECT_ID('dbo.course_sections') IS NULL
        EXEC(N'INSERT #original_assignments SELECT id,teacher_id,subject_id,semester,NULL FROM dbo.teaching_assignments WITH(TABLOCKX,HOLDLOCK)');
    ELSE
    BEGIN
        EXEC(N'INSERT #original_assignments SELECT id,teacher_id,subject_id,semester,section_id FROM dbo.teaching_assignments WITH(TABLOCKX,HOLDLOCK)');
        EXEC(N'INSERT #original_roster SELECT section_id,student_id,subject_id,semester FROM dbo.enrollments WITH(TABLOCKX,HOLDLOCK)');
    END;
END
ELSE
BEGIN
    EXEC(N'INSERT #original_grades SELECT id,student_id,subject_id,semester,score,status,updated_at FROM dbo.v_visible_grades WITH(HOLDLOCK)');
    EXEC(N'INSERT #original_assignments SELECT id,teacher_id,subject_id,semester,section_id FROM dbo.v_section_assignments WITH(HOLDLOCK)');
    EXEC(N'INSERT #original_roster SELECT section_id,student_id,subject_id,semester FROM dbo.v_roster WITH(HOLDLOCK)');
END;
GO
$schema
GO
IF @@TRANCOUNT <> 1 THROW 51001, 'Unexpected transaction state.', 1;
IF COL_LENGTH('dbo.students','class_name') IS NOT NULL
   OR EXISTS (SELECT * FROM #original_students EXCEPT
       SELECT id, user_id, student_code, full_name, email, phone, class_id, date_of_birth, gender FROM dbo.students)
   OR (SELECT COUNT(*) FROM #original_students)<>(SELECT COUNT(*) FROM dbo.students)
    THROW 51010, 'Student data preservation check failed.', 1;
IF EXISTS (SELECT * FROM #original_grades EXCEPT SELECT id,student_id,subject_id,semester,score,status,updated_at FROM dbo.v_grade_details)
   OR (SELECT COUNT(*) FROM #original_grades)<>(SELECT COUNT(*) FROM dbo.grades)
    THROW 51002, 'Grade preservation check failed.', 1;
IF EXISTS (SELECT 1 FROM #original_assignments o WHERE NOT EXISTS (
    SELECT 1 FROM dbo.v_section_assignments a WHERE a.id=o.id AND a.teacher_id=o.teacher_id AND a.subject_id=o.subject_id
      AND a.semester=o.semester AND (o.section_id IS NULL OR o.section_id=a.section_id)))
   OR (SELECT COUNT(*) FROM #original_assignments)<>(SELECT COUNT(*) FROM dbo.teaching_assignments)
    THROW 51003, 'Assignment preservation check failed.', 1;
IF EXISTS (SELECT * FROM #original_roster EXCEPT SELECT section_id,student_id,subject_id,semester FROM dbo.v_roster)
   OR (EXISTS (SELECT 1 FROM #original_roster) AND (SELECT COUNT(*) FROM #original_roster)<>(SELECT COUNT(*) FROM dbo.enrollments))
    THROW 51004, 'Enrollment preservation check failed.', 1;
IF EXISTS (SELECT * FROM #original_audit EXCEPT
           SELECT id,table_name,action,record_id,old_value,new_value,changed_by,changed_at FROM dbo.audit_logs)
   OR (SELECT COUNT(*) FROM #original_audit)<>(SELECT COUNT(*) FROM dbo.audit_logs)
    THROW 51008, 'Audit history preservation check failed.', 1;
SELECT COUNT(*) AS enrollments,COUNT(g.id) AS grades,COUNT(*)-COUNT(g.id) AS ungraded,
       (SELECT COUNT(*) FROM dbo.teaching_assignments) AS assignments
FROM dbo.enrollments e LEFT JOIN dbo.grades g ON g.enrollment_id=e.id;
COMMIT;
PRINT 'StudyHub schema upgraded. Sign in again.';
"@
Invoke-StudyHubSql $Server $Database $sql
