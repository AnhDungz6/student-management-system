<?php
require_once APP_ROOT . '/app/services/ClassService.php';

class ClassController
{
    public function index()
    {
        $role      = $_SESSION['user_role'] ?? 'admin';
        $teacherId = $_SESSION['teacher_id'] ?? null;
        $service   = new ClassService();

        $classes      = $service->getClasses($role, $teacherId);
        $teachers     = ($role === 'admin') ? $service->getAllTeachers() : [];
        $flashSuccess = $_SESSION['flash_success'] ?? null;
        $flashError   = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_success'], $_SESSION['flash_error']);

        include APP_ROOT . '/app/views/class/index.php';
    }

    public function store()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $code = trim($_POST['class_code'] ?? '');
            $name = trim($_POST['class_name'] ?? '');
            $max  = (int)($_POST['max_students'] ?? 40);
            $adv  = (int)($_POST['advisor_id'] ?? 0);

            if ($code === '' || $name === '') {
                $_SESSION['flash_error'] = 'Vui lòng nhập đầy đủ mã lớp và tên lớp!';
            } else {
                try {
                    (new ClassService())->addClass($code, $name, $max, $adv ?: null);
                    $_SESSION['flash_success'] = "Đã thêm lớp {$code} thành công!";
                } catch (PDOException $e) {
                    $_SESSION['flash_error'] = 'Lỗi thêm lớp (mã lớp có thể đã tồn tại): ' . ($e->errorInfo[2] ?? $e->getMessage());
                }
            }
        }
        header('Location: ?controller=class&action=index');
        exit;
    }

    public function delete($id)
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST' && !empty($id)) {
            try {
                (new ClassService())->deleteClass($id);
                $_SESSION['flash_success'] = 'Đã xóa lớp học thành công!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Không thể xóa lớp học: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=class&action=index');
        exit;
    }
}
