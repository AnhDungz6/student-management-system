<?php
require_once APP_ROOT . '/app/services/AccountService.php';

class AccountController
{
    public function index()
    {
        $service      = new AccountService();
        $keyword      = trim($_GET['keyword'] ?? '');
        $roleFilter   = trim($_GET['role'] ?? '');
        $users        = $service->getAllUsers($keyword, $roleFilter);
        $classes      = $service->getAllClasses();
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

            $extra = [
                'student_code' => $_POST['student_code'] ?? '',
                'class_id'     => (int)($_POST['class_id'] ?? 0),
                'gender'       => $_POST['gender'] ?? 'Nam',
                'teacher_code' => $_POST['teacher_code'] ?? '',
                'department'   => $_POST['department'] ?? 'Công nghệ thông tin',
            ];

            if ($fullname === '' || $email === '' || strlen($password) < 6) {
                $_SESSION['flash_error'] = 'Vui lòng nhập đầy đủ họ tên, email và mật khẩu (tối thiểu 6 ký tự)!';
            } elseif ($role === 'student' && trim($extra['student_code']) === '') {
                $_SESSION['flash_error'] = 'Vui lòng nhập mã sinh viên khi tạo tài khoản sinh viên!';
            } else {
                try {
                    (new AccountService())->createUser(
                        $fullname,
                        $email,
                        $password,
                        $role,
                        $extra,
                        $_SESSION['user_email'] ?? 'admin'
                    );
                    $_SESSION['flash_success'] = "Đã tạo tài khoản {$email} cùng hồ sơ tương ứng thành công!";
                } catch (PDOException $e) {
                    $_SESSION['flash_error'] = 'Không thể tạo tài khoản: ' . ($e->errorInfo[2] ?? $e->getMessage());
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
                $_SESSION['flash_error'] = 'Không thể xóa tài khoản: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=account&action=index');
        exit;
    }
}
