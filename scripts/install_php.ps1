# ============================================================================
# scripts/install_php.ps1
# Tự động cài đặt PHP 8.4 NTS x64 + PDO_SQLSRV vào runtime/php/ (không phụ thuộc ổ D)
# ============================================================================
$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'

$projectRoot = Split-Path -Parent $PSScriptRoot
$phpDir      = Join-Path $projectRoot 'runtime\php'
$phpExe      = Join-Path $phpDir 'php.exe'
$extDir      = Join-Path $phpDir 'ext'
$tmpDir      = Join-Path $projectRoot 'runtime\_tmp'

# Nếu đã có sẵn runtime/php/php.exe và đã nạp pdo_sqlsrv -> bỏ qua tải lại
if (Test-Path $phpExe) {
    $mods = (& $phpExe -m 2>&1) -join "`n"
    if ($mods -match 'pdo_sqlsrv') {
        Write-Host "[OK]   PHP 8.4 + PDO_SQLSRV da san sang tai runtime\php\" -ForegroundColor Green
        exit 0
    }
}

New-Item -ItemType Directory -Force -Path $phpDir | Out-Null
New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

# 1. Tìm bản PHP 8.4 NTS x64 mới nhất trên windows.php.net
Write-Host "[...]  Dang tim va tai PHP 8.4 NTS x64 vao runtime\php\ ..." -ForegroundColor Cyan
$relPage = (Invoke-WebRequest -Uri 'https://windows.php.net/downloads/releases/' -UseBasicParsing).Content
$phpMatches = [regex]::Matches($relPage, 'php-8\.4\.\d+-nts-Win32-vs17-x64\.zip')
$phpFileName = ($phpMatches | ForEach-Object { $_.Value } | Select-Object -Unique | Sort-Object -Descending | Select-Object -First 1)
if (-not $phpFileName) {
    $phpFileName = 'php-8.4.29-nts-Win32-vs17-x64.zip'
}
$phpUrl = "https://windows.php.net/downloads/releases/$phpFileName"
$phpZip = Join-Path $tmpDir 'php84.zip'

Invoke-WebRequest -Uri $phpUrl -OutFile $phpZip -UseBasicParsing
Expand-Archive -Path $phpZip -DestinationPath $phpDir -Force
Write-Host "[OK]   Tai & giai nen PHP 8.4 ($phpFileName)" -ForegroundColor Green

# 2. Tải Microsoft Drivers for PHP for SQL Server (msphpsql) mới nhất
Write-Host "[...]  Dang tai Microsoft PDO_SQLSRV Driver..." -ForegroundColor Cyan
$msRel = Invoke-RestMethod -Uri 'https://api.github.com/repos/microsoft/msphpsql/releases/latest' -Headers @{ 'User-Agent' = 'StudyHub-Setup' }
$winAsset = $msRel.assets | Where-Object { $_.name -match '^Windows_.*\.zip$' } | Select-Object -First 1
if (-not $winAsset) {
    throw "Khong tim thay goi Windows zip trong microsoft/msphpsql release $($msRel.tag_name)."
}
$drvZip = Join-Path $tmpDir 'msphpsql.zip'
$drvDir = Join-Path $tmpDir 'drv'
Invoke-WebRequest -Uri $winAsset.browser_download_url -OutFile $drvZip -UseBasicParsing
Expand-Archive -Path $drvZip -DestinationPath $drvDir -Force

$pdoDll = Get-ChildItem -Path $drvDir -Recurse -Filter '*pdo_sqlsrv_84_nts_x64.dll' | Select-Object -First 1
if (-not $pdoDll) {
    throw "Khong tim thay DLL php_pdo_sqlsrv_84_nts_x64.dll trong goi driver."
}
Copy-Item -Path $pdoDll.FullName -Destination $extDir -Force
Write-Host "[OK]   Cai dat PDO_SQLSRV ($($pdoDll.Name))" -ForegroundColor Green

# 3. Sinh php.ini cục bộ với đường dẫn động theo máy hiện tại
$iniContent = @"
[PHP]
engine = On
short_open_tag = Off
display_errors = On
error_reporting = E_ALL
memory_limit = 256M
post_max_size = 32M
upload_max_filesize = 32M
default_charset = "UTF-8"
extension_dir = "$extDir"

extension=$($pdoDll.Name)
extension=mbstring
extension=openssl
extension=fileinfo

[Date]
date.timezone = Asia/Ho_Chi_Minh

[Session]
session.save_handler = files
session.use_strict_mode = 1
session.cookie_httponly = 1
"@
Set-Content -Path (Join-Path $phpDir 'php.ini') -Value $iniContent -Encoding ASCII

# Dọn thư mục tạm
Remove-Item -Path $tmpDir -Recurse -Force -ErrorAction SilentlyContinue

# Xác minh PHP + PDO_SQLSRV
$checkMods = (& $phpExe -m 2>&1) -join "`n"
if ($checkMods -notmatch 'pdo_sqlsrv') {
    throw "Khong the nap extension pdo_sqlsrv trong runtime\php\php.exe."
}
Write-Host "[OK]   Cau hinh PHP & xac minh pdo_sqlsrv thanh cong" -ForegroundColor Green
exit 0
