@echo off
chcp 65001 >nul
title StudyHub - Student Management System (SQL Server 2022)
cd /d "%~dp0"

echo ==============================================
echo         STUDYHUB MANAGEMENT SYSTEM
echo ==============================================
echo.

set "PHP_BIN="
if exist "%~dp0runtime\php\php.exe" set "PHP_BIN=%~dp0runtime\php\php.exe"
if not defined PHP_BIN if exist "D:\PHP\php.exe" set "PHP_BIN=D:\PHP\php.exe"
if not defined PHP_BIN if exist "C:\PHP\php.exe" set "PHP_BIN=C:\PHP\php.exe"
if not defined PHP_BIN (
    where php >nul 2>&1
    if not errorlevel 1 set "PHP_BIN=php"
)

if not defined PHP_BIN (
    echo [LOI] Chua tim thay PHP! Hay chay file setup.bat truoc de tu dong tai PHP 8.4 + PDO_SQLSRV.
    pause
    exit /b 1
)

if not exist "%~dp0.env" (
    echo [LOI] Chua tim thay file cau hinh .env! Hay chay file setup.bat truoc.
    pause
    exit /b 1
)

echo PHP Runtime : %PHP_BIN%
echo Database    : Microsoft SQL Server 2022 (StudyHub_HQTCSDL)
echo Website     : http://127.0.0.1:8000
echo.
echo Dang mo trinh duyet... (Giu cua so nay mo khi su dung web; nhan Ctrl+C de dung)
echo.

start "" "http://127.0.0.1:8000"
"%PHP_BIN%" -S 127.0.0.1:8000 -t public

pause
