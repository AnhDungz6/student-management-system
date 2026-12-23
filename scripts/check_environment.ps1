# ============================================================================
# scripts/check_environment.ps1
# Kiểm tra môi trường Windows, SQL Server, ODBC Driver 17/18, sqlcmd & VC++
# ============================================================================
$ErrorActionPreference = 'Stop'
$hasError = $false

# 1. Windows 64-bit
if ([Environment]::Is64BitOperatingSystem) {
    Write-Host "[OK]   Kiem tra moi truong Windows (64-bit)" -ForegroundColor Green
} else {
    Write-Host "[FAIL] He thong phai la Windows 64-bit." -ForegroundColor Red
    $hasError = $true
}

# 2. SQL Server Service
$sqlSvcs = Get-Service | Where-Object { $_.Name -match '^MSSQL(\$|SERVER)' -and $_.Status -eq 'Running' }
if ($sqlSvcs) {
    $names = ($sqlSvcs | ForEach-Object { $_.Name }) -join ', '
    Write-Host "[OK]   Phat hien SQL Server dang chay ($names)" -ForegroundColor Green
} else {
    Write-Host "[FAIL] Khong phat hien dich vu SQL Server nao dang chay!" -ForegroundColor Red
    Write-Host "       Hay mo Services (services.msc) hoac SQL Server Configuration Manager de khoi dong SQL Server." -ForegroundColor Yellow
    $hasError = $true
}

# 3. ODBC Driver 17 / 18 for SQL Server (64-bit)
$odbc = Get-OdbcDriver | Where-Object { $_.Name -match 'ODBC Driver 1[78] for SQL Server' -and $_.Platform -eq '64-bit' } | Select-Object -First 1
if ($odbc) {
    Write-Host "[OK]   Kiem tra ODBC Driver ($($odbc.Name))" -ForegroundColor Green
} else {
    Write-Host "[FAIL] Thieu Microsoft ODBC Driver 17 hoac 18 for SQL Server (64-bit)." -ForegroundColor Red
    Write-Host "       Tai tai: https://learn.microsoft.com/en-us/sql/connect/odbc/download-odbc-driver-for-sql-server" -ForegroundColor Yellow
    $hasError = $true
}

# 4. sqlcmd
$sqlcmd = Get-Command sqlcmd -ErrorAction SilentlyContinue
if ($sqlcmd) {
    Write-Host "[OK]   Kiem tra SQLCMD ($($sqlcmd.Source))" -ForegroundColor Green
} else {
    Write-Host "[FAIL] Khong tim thay sqlcmd trong PATH!" -ForegroundColor Red
    Write-Host "       Tai tai: https://learn.microsoft.com/en-us/sql/tools/sqlcmd/sqlcmd-download-install" -ForegroundColor Yellow
    $hasError = $true
}

# 5. Visual C++ Redistributable x64
$vc = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64' -ErrorAction SilentlyContinue
if ($vc -and $vc.Installed -eq 1) {
    Write-Host "[OK]   Kiem tra Visual C++ Redistributable x64 ($($vc.Version))" -ForegroundColor Green
} else {
    Write-Host "[WARN] Khong xac minh duoc Visual C++ 2015-2022 Redistributable x64. Neu PHP bao loi thieu VCRUNTIME140.dll, hay cai dat VC++ x64." -ForegroundColor Yellow
}

if ($hasError) {
    exit 1
}
exit 0
