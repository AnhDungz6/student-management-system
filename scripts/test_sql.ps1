param([string]$Server = 'localhost')
. "$PSScriptRoot\database_tools.ps1"
$db = 'StudyHub_Test_' + [Guid]::NewGuid().ToString('N')
$schema = Get-StudyHubSchema -Database $db -Seed
$tests = [IO.File]::ReadAllText((Join-Path $project 'sql\10_TestCases.sql'))
Invoke-StudyHubSql $Server master "CREATE DATABASE [$db] COLLATE Vietnamese_100_CI_AS_SC_UTF8;"
try {
    Write-Host "Testing $db"
    Invoke-StudyHubSql $Server $db $schema
    # Reapply the non-seeding migration in one transaction, as on an existing installation.
    $upgrade = Get-StudyHubSchema -Database $db
    Invoke-StudyHubSql $Server $db @"
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
$upgrade
GO
IF @@TRANCOUNT <> 1 THROW 51001, 'Unexpected transaction state.', 1;
COMMIT;
"@
    $php = Join-Path $project 'runtime\php\php.exe'
    if (!(Test-Path -LiteralPath $php)) { $php = (Get-Command php.exe).Source }
    & $php "$PSScriptRoot\test_app.php" $Server $db
    if ($LASTEXITCODE -ne 0) { throw 'PHP integration failed.' }
    Invoke-StudyHubSql $Server $db $tests
} finally {
    if ($db -cmatch '^StudyHub_Test_[a-f0-9]{32}$') {
        Invoke-StudyHubSql $Server master "ALTER DATABASE [$db] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$db];"
        Write-Host "Removed $db"
    }
}
