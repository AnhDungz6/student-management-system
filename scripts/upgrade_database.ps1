param([string]$Server = 'localhost')
. "$PSScriptRoot\database_tools.ps1"
$db = 'StudyHub_HQTCSDL'
$schema = Get-StudyHubSchema -Database $db
$sql = @"
SET XACT_ABORT ON;
IF OBJECT_ID('dbo.grades') IS NULL THROW 51000, 'Run setup.bat for a new database.', 1;
SET LOCK_TIMEOUT 15000;
BEGIN TRANSACTION;
SELECT * INTO #original_grades FROM dbo.grades WITH (HOLDLOCK);
SELECT id, teacher_id, class_id, subject_id, semester INTO #original_assignments
FROM dbo.teaching_assignments WITH (HOLDLOCK);
GO
$schema
GO
IF @@TRANCOUNT <> 1 THROW 51001, 'Unexpected transaction state.', 1;
IF EXISTS (SELECT * FROM #original_grades EXCEPT SELECT * FROM dbo.grades)
   OR (SELECT COUNT(*) FROM #original_grades)<>(SELECT COUNT(*) FROM dbo.v_grade_details)
    THROW 51002, 'Grade preservation check failed.', 1;
IF EXISTS (SELECT * FROM #original_assignments EXCEPT SELECT id,teacher_id,class_id,subject_id,semester FROM dbo.teaching_assignments)
   OR (SELECT COUNT(*) FROM #original_assignments)<>(SELECT COUNT(*) FROM dbo.teaching_assignments)
    THROW 51003, 'Assignment preservation check failed.', 1;
COMMIT;
PRINT 'StudyHub schema upgraded. Sign in again.';
"@
Invoke-StudyHubSql $Server $db $sql
