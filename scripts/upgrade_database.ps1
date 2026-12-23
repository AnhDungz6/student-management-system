param([string]$Server = 'localhost')
. "$PSScriptRoot\database_tools.ps1"
$db = 'StudyHub_HQTCSDL'
$schema = Get-StudyHubSchema -Database $db
$sql = @"
SET XACT_ABORT ON;
IF OBJECT_ID('dbo.grades') IS NULL THROW 51000, 'Run setup.bat for a new database.', 1;
BEGIN TRANSACTION;
GO
$schema
GO
IF @@TRANCOUNT <> 1 THROW 51001, 'Unexpected transaction state.', 1;
COMMIT;
PRINT 'StudyHub schema upgraded. Sign in again.';
"@
Invoke-StudyHubSql $Server $db $sql
