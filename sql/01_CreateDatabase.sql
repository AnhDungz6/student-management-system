-- ============================================================================
-- 01_CreateDatabase.sql
-- Khởi tạo cơ sở dữ liệu StudyHub_HQTCSDL an toàn (KHÔNG xóa CSDL nếu đã tồn tại)
-- Muốn xóa & khởi tạo lại từ đầu, sử dụng script reset_database.bat
-- ============================================================================
USE master;
GO

IF DB_ID(N'StudyHub_HQTCSDL') IS NULL
BEGIN
    CREATE DATABASE StudyHub_HQTCSDL
        COLLATE Vietnamese_100_CI_AS_SC_UTF8;
    PRINT N'[OK] Da tao moi CSDL StudyHub_HQTCSDL.';
END
ELSE
BEGIN
    PRINT N'[INFO] CSDL StudyHub_HQTCSDL da ton tai - giu nguyen du lieu hien co.';
END
GO

USE StudyHub_HQTCSDL;
GO
