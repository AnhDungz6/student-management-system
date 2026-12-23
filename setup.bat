@echo off
chcp 65001 >nul
title StudyHub - Auto Setup (SQL Server 2022 + PHP 8.4)
cd /d "%~dp0"

echo ==============================================
echo          STUDYHUB - AUTO SETUP
echo ==============================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\check_environment.ps1"
if errorlevel 1 (
    echo.
    echo [LOI] Moi truong chua du dieu kien. Vui long khac phuc cac muc [FAIL] o tren roi chay lai setup.bat.
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\install_php.ps1"
if errorlevel 1 (
    echo.
    echo [LOI] Cai dat PHP 8.4 + PDO_SQLSRV that bai.
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\setup_database.ps1"
if errorlevel 1 (
    echo.
    echo [LOI] Khoi tao CSDL StudyHub_HQTCSDL that bai.
    pause
    exit /b 1
)

echo.
echo ==============================================
echo             CAI DAT THANH CONG!
echo ==============================================
echo Hay nhan dup file start.bat de mo website.
echo.
pause
