@echo off
chcp 65001 >nul
title StudyHub - Reset Database (StudyHub_HQTCSDL)
cd /d "%~dp0"

echo ==============================================
echo      CANH BAO: KHOI TAO LAI CO SO DU LIEU
echo ==============================================
echo Thao tac nay se XOA TOAN BO du lieu hien tai trong
echo CSDL StudyHub_HQTCSDL va nap lai du lieu mau ban dau.
echo.
set /p CONFIRM=Nhap chinh xac tu RESET de xac nhan: 

if /I not "%CONFIRM%"=="RESET" (
    echo.
    echo Da huy thao tac. Du lieu cua ban van an toan.
    pause
    exit /b 0
)

echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\setup_database.ps1" -Reset
if errorlevel 1 (
    echo.
    echo [LOI] Khoi tao lai CSDL that bai.
    pause
    exit /b 1
)

echo.
echo [OK] Da khoi tao lai CSDL StudyHub_HQTCSDL thanh cong!
pause
