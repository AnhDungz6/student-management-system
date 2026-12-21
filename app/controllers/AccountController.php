<?php
require_once APP_ROOT . '/app/services/AccountService.php';

class AccountController
{
    public function index()
    {
        $service      = new AccountService();
        $users        = $service->getAllUsers();
        $flashSuccess = $_SESSION['flash_success'] ?? null;
        $flashError   = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_success'], $_SESSION['flash_error']);

        include APP_ROOT . '/app/views/account/index.php';
    }

    public function store()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $fullname = trim($_POST['fullname'] ?? '');
            $email    = trim($_POST['email'] ?? '');
            $password = $_POST['password'] ?? '';
            $role     = $_POST['role'] ?? 'student';

            if ($fullname === '' || $email === '' || strlen($password) < 6) {
                $_SESSION['flash_error'] = 'Vui lòng nhập đầy đủ họ tên, email và mật khẩu (tối thiểu 6 ký tự)!';
            } else {
                try {
                    (new AccountService())->createUser($fullname, $email, $password, $role);
                    $_SESSION['flash_success'] = "Đã tạo tài khoản {$email} ({$role}) thành công!";
                } catch (PDOException $e) {
                    $_SESSION['flash_error'] = 'Không thể tạo tài khoản (email có thể đã tồn tại): ' . ($e->errorInfo[2] ?? $e->getMessage());
                }
            }
        }
        header('Location: ?controller=account&action=index');
        exit;
    }

    public function delete($id)
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST' && !empty($id)) {
            try {
                (new AccountService())->deleteUser($id);
                $_SESSION['flash_success'] = 'Đã xóa tài khoản thành công!';
            } catch (PDOException $e) {
                // Trigger trg_users_before_delete chan xoa admin cuoi cung
                $_SESSION['flash_error'] = 'Trigger chặn xóa: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=account&action=index');
        exit;
    }
}
