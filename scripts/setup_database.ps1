# ============================================================================
# scripts/setup_database.ps1
# Khởi tạo / cập nhật CSDL StudyHub_HQTCSDL an toàn + sinh file .env cục bộ
# Hỗ trợ -Reset (dùng bởi reset_database.bat) và -ServerName (không cần hỏi tay)
# ============================================================================
param(
    [string]$ServerName = '',
    [switch]$Reset
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$sqlDir      = Join-Path $projectRoot 'sql'
$envPath     = Join-Path $projectRoot '.env'
$phpExe      = Join-Path $projectRoot 'runtime\php\php.exe'

function New-StrongPassword {
    param([string]$Prefix = 'Sh')
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
    $bytes = New-Object byte[] 12
    $rng   = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $rand  = -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
    return "${Prefix}@${rand}9!"
}

function Read-EnvMap {
    param([string]$Path)
    $map = @{}
    if (Test-Path $Path) {
        foreach ($line in (Get-Content -Path $Path -Encoding UTF8)) {
            $t = $line.Trim()
            if ($t -eq '' -or $t.StartsWith('#') -or -not $t.Contains('=')) { continue }
            $idx = $t.IndexOf('=')
            $k = $t.Substring(0, $idx).Trim()
            $v = $t.Substring($idx + 1).Trim().Trim('"').Trim("'")
            $map[$k] = $v
        }
    }
    return $map
}

# 1. Chọn SQL Server Instance (nếu chưa truyền -ServerName)
if ([string]::IsNullOrWhiteSpace($ServerName)) {
    $existingEnv = Read-EnvMap -Path $envPath
    if ($Reset -and $existingEnv.ContainsKey('DB_HOST') -and $existingEnv['DB_HOST']) {
        $ServerName = $existingEnv['DB_HOST']
    } else {
        Write-Host ""
        Write-Host "Chon SQL Server Instance:" -ForegroundColor Yellow
        Write-Host "  [1] localhost (SQL Server mac dinh)"
        Write-Host "  [2] .\SQLEXPRESS (SQL Server Express)"
        Write-Host "  [3] Nhap ten Server khac"
        $choice = Read-Host "Lua chon [1-3] (mac dinh 1)"
        switch ($choice) {
            '2' { $ServerName = '.\SQLEXPRESS' }
            '3' { $ServerName = (Read-Host "Nhap ten SQL Server (vi du: .\MSSQLSERVER01)").Trim() }
            default { $ServerName = 'localhost' }
        }
    }
}

# 2. Kiểm tra kết nối, Mixed Mode & quyền tạo DB / Login
Write-Host "[...]  Dang ket noi toi SQL Server ($ServerName)..." -ForegroundColor Cyan
$checkRaw = & sqlcmd -S $ServerName -E -C -I -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(SERVERPROPERTY('IsIntegratedSecurityOnly') AS INT), IS_SRVROLEMEMBER('sysadmin'), IS_SRVROLEMEMBER('dbcreator'), IS_SRVROLEMEMBER('securityadmin'), CASE WHEN DB_ID(N'StudyHub_HQTCSDL') IS NOT NULL THEN 1 ELSE 0 END;" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "[FAIL] Khong the ket noi toi SQL Server '$ServerName' bang Windows Authentication!" -ForegroundColor Red
    Write-Host ($checkRaw -join "`n") -ForegroundColor DarkGray
    exit 1
}

$checkLine = ($checkRaw | Where-Object { $_ -match '^\d+\s+\d+\s+\d+\s+\d+\s+\d+' } | Select-Object -First 1)
if (-not $checkLine) {
    Write-Host "[FAIL] Khong doc duoc trang thai SQL Server." -ForegroundColor Red
    exit 1
}
$parts = $checkLine.Trim() -split '\s+'
$winOnly      = [int]$parts[0]
$isSysAdmin   = [int]$parts[1]
$isDbCreator  = [int]$parts[2]
$isSecAdmin   = [int]$parts[3]
$dbExists     = [int]$parts[4]

Write-Host "[OK]   Ket noi SQL Server ($ServerName)" -ForegroundColor Green

if ($winOnly -eq 1) {
    Write-Host "[FAIL] SQL Server '$ServerName' dang o che do Windows Authentication Only!" -ForegroundColor Red
    Write-Host "       Hay bat Mixed Mode truoc khi tiep tuc:" -ForegroundColor Yellow
    Write-Host "         1. Mo SSMS -> Chuot phai vao Server -> Properties -> Security" -ForegroundColor Yellow
    Write-Host "         2. Chon 'SQL Server and Windows Authentication mode' -> OK" -ForegroundColor Yellow
    Write-Host "         3. Chuot phai vao Server -> Restart (khoi dong lai SQL Server)" -ForegroundColor Yellow
    exit 1
}
Write-Host "[OK]   Kiem tra che do Mixed Mode Authentication" -ForegroundColor Green

if ($isSysAdmin -ne 1 -and ($isDbCreator -ne 1 -or $isSecAdmin -ne 1)) {
    Write-Host "[FAIL] Tai khoan Windows hien tai khong du quyen tao Database/Login (can sysadmin hoac dbcreator + securityadmin)." -ForegroundColor Red
    exit 1
}
Write-Host "[OK]   Kiem tra quyen quan tri (tao Database & Login)" -ForegroundColor Green

# 3. Sinh hoặc đọc file .env cục bộ (KHÔNG lưu mật khẩu trong code Git)
$envMap = Read-EnvMap -Path $envPath
$adminPass   = if ($envMap['DB_ADMIN_PASS'])   { $envMap['DB_ADMIN_PASS'] }   else { New-StrongPassword 'Adm' }
$teacherPass = if ($envMap['DB_TEACHER_PASS']) { $envMap['DB_TEACHER_PASS'] } else { New-StrongPassword 'Tch' }
$studentPass = if ($envMap['DB_STUDENT_PASS']) { $envMap['DB_STUDENT_PASS'] } else { New-StrongPassword 'Stu' }
$authPass    = if ($envMap['DB_AUTH_PASS'])    { $envMap['DB_AUTH_PASS'] }    else { New-StrongPassword 'Ath' }

$envContent = @"
# File cau hinh cuc bo (duoc tu dong sinh boi setup.bat - KHONG push len GitHub)
APP_DOMAIN=http://127.0.0.1:8000/

DB_HOST=$ServerName
DB_NAME=StudyHub_HQTCSDL

DB_ADMIN_USER=studyhub_admin
DB_ADMIN_PASS=$adminPass

DB_TEACHER_USER=studyhub_teacher
DB_TEACHER_PASS=$teacherPass

DB_STUDENT_USER=studyhub_student
DB_STUDENT_PASS=$studentPass

DB_AUTH_USER=studyhub_auth
DB_AUTH_PASS=$authPass
"@
Set-Content -Path $envPath -Value $envContent -Encoding UTF8
Write-Host "[OK]   Luu cau hinh ket noi vao file .env cuc bo" -ForegroundColor Green

# 4. Nếu là -Reset -> xóa CSDL cũ trước khi chạy lại 01..09
if ($Reset -and $dbExists -eq 1) {
    Write-Host "[...]  Dang xoa CSDL StudyHub_HQTCSDL de khoi tao lai tu dau..." -ForegroundColor Yellow
    & sqlcmd -S $ServerName -E -C -I -b -Q "USE master; ALTER DATABASE StudyHub_HQTCSDL SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE StudyHub_HQTCSDL;"
    if ($LASTEXITCODE -ne 0) { exit 1 }
    $dbExists = 0
}

# 5. Chạy các script SQL theo đúng thứ tự (bảo toàn dữ liệu nếu CSDL đã tồn tại)
if ($dbExists -eq 1) {
    Write-Host "[INFO] CSDL StudyHub_HQTCSDL da ton tai -> Giu nguyen du lieu, chi dong bo doi tuong SQL & phan quyen." -ForegroundColor Yellow
    Write-Host "       (Muon xoa sach va nap lai du lieu mau, hay chay file reset_database.bat)" -ForegroundColor Yellow
}

$orderedScripts = @(
    @{ file = '01_CreateDatabase.sql';   label = 'Khoi tao Database StudyHub_HQTCSDL' },
    @{ file = '02_CreateTables.sql';     label = 'Tao 13 bang & rang buoc' },
    @{ file = '03_InsertData.sql';       label = 'Nap du lieu mau (neu bang dang trong)' },
    @{ file = '03b_Sections.sql'; label = 'Chuan hoa nam hoc, lop hoc phan va diem' },
    @{ file = '04_Functions.sql';        label = 'Tao ham va cac view theo phien' },
    @{ file = '05_Views.sql';            label = 'Tao 5 Views' },
    @{ file = '06_StoredProcedures.sql'; label = 'Tao thu tuc nghiep vu' },
    @{ file = '07_Triggers.sql';         label = 'Tao 11 Triggers da ban ghi' },
    @{ file = '08_Transactions.sql';     label = 'Tao 5 Transactions ACID' }
)

foreach ($step in $orderedScripts) {
    if ($dbExists -eq 1 -and $step.file -eq '02_CreateTables.sql') {
        # Thực hiện toàn bộ thay đổi lược đồ và kiểm tra dữ liệu trong cùng giao dịch.
        & "$PSScriptRoot\upgrade_database.ps1" -Server $ServerName -SkipSecurity
        break
    }
    $path = Join-Path $sqlDir $step.file
    & sqlcmd -S $ServerName -E -C -I -b -f 65001 -i $path > $null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL] Loi khi chay $($step.file)" -ForegroundColor Red
        exit 1
    }
    Write-Host "[OK]   $($step.label)" -ForegroundColor Green
}

# 6. Chạy 09_Security.sql với mật khẩu lấy từ .env (KHÔNG đổi mật khẩu Login nếu đã tồn tại)
$secRaw = Get-Content -Path (Join-Path $sqlDir '09_Security.sql') -Raw -Encoding UTF8
$secRaw = $secRaw.Replace('__STUDYHUB_ADMIN_PASS__',   $adminPass.Replace("'", "''"))
$secRaw = $secRaw.Replace('__STUDYHUB_TEACHER_PASS__', $teacherPass.Replace("'", "''"))
$secRaw = $secRaw.Replace('__STUDYHUB_STUDENT_PASS__', $studentPass.Replace("'", "''"))
$secRaw = $secRaw.Replace('__STUDYHUB_AUTH_PASS__',    $authPass.Replace("'", "''"))

$tmpSec = Join-Path $projectRoot 'runtime\_tmp_security.sql'
New-Item -ItemType Directory -Force -Path (Split-Path $tmpSec) | Out-Null
[System.IO.File]::WriteAllText($tmpSec, $secRaw, (New-Object System.Text.UTF8Encoding($true)))
try {
    & sqlcmd -S $ServerName -E -C -I -b -f 65001 -i $tmpSec > $null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL] Loi khi thiet lap phan quyen SQL Server (09_Security.sql)." -ForegroundColor Red
        exit 1
    }
} finally {
    Remove-Item -Path $tmpSec -Force -ErrorAction SilentlyContinue
}
Write-Host "[OK]   Thiet lap phan quyen SQL Server (4 Login, 4 User, 4 Role)" -ForegroundColor Green

# 7. Kiểm tra kết nối thực tế từ PHP PDO_SQLSRV bằng tài khoản studyhub_auth & studyhub_admin
if (Test-Path $phpExe) {
    $testPhp = @'
require_once __DIR__ . '/app/config/config.php';
// Test SQL credentials only. No user session is created during installation.
foreach (DB_ROLE_ACCOUNTS as $role => $account) {
    try {
        $pdo = new PDO('sqlsrv:Server='.DB_HOST.';Database='.DB_NAME.';TrustServerCertificate=1',
                       $account['user'], $account['pass'], [PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION]);
        if ($pdo->query('SELECT USER_NAME()')->fetchColumn() !== 'user_'.$role) {
            throw new RuntimeException('Unexpected database principal');
        }
    } catch (Throwable $e) {
        fwrite(STDERR, "Ket noi that bai cho role [$role]".PHP_EOL);
        exit(1);
    }
}
echo "ALL_4_LOGINS_CONNECTED";
'@
    $tmpTest = Join-Path $projectRoot 'runtime\_tmp_conn_test.php'
    Set-Content -Path $tmpTest -Value "<?php`n$testPhp" -Encoding UTF8
    try {
        # Fix relative path from runtime/
        $testPhpFixed = $testPhp.Replace("__DIR__ . '/app/config/config.php'", "dirname(__DIR__) . '/app/config/config.php'")
        Set-Content -Path $tmpTest -Value "<?php`n$testPhpFixed" -Encoding UTF8
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $out = & $phpExe $tmpTest 2>&1
        $phpExit = $LASTEXITCODE
        $ErrorActionPreference = $prevEap
        if ($phpExit -ne 0) {
            Write-Host "[WARN] Khong the dang nhap bang 1 trong 4 SQL Login (co the Login da ton tai tu truoc voi mat khau khac file .env):" -ForegroundColor Yellow
            Write-Host ($out -join "`n") -ForegroundColor Yellow
            Write-Host "       Hay cap nhat mat khau trong file .env cho khop voi Login tren SQL Server cua ban." -ForegroundColor Yellow
        } else {
            Write-Host "[OK]   Kiem tra ket noi ung dung PHP (PDO_SQLSRV voi ca 4 Login)" -ForegroundColor Green
        }
    } finally {
        Remove-Item -Path $tmpTest -Force -ErrorAction SilentlyContinue
    }
}

exit 0
