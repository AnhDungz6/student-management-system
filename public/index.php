<?php

if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

require_once __DIR__ . '/../app/config/config.php';
require_once APP_ROOT . '/app/libs/DbConnection.php';

$controller = $_GET['controller'] ?? '';
$action     = $_GET['action'] ?? '';
$id         = $_GET['id'] ?? null;

$isLoggedIn = isset($_SESSION['user_id']);
$role       = $_SESSION['user_role'] ?? '';

// 1. Chua dang nhap -> Chi cho phep dang nhap
if (!$isLoggedIn) {
    require_once APP_ROOT . '/app/controllers/AuthController.php';
    $authController = new AuthController();

    if ($controller === 'auth') {
        if ($action === 'login' || empty($action)) {
            if ($_SERVER['REQUEST_METHOD'] === 'POST') {
                $authController->processLogin();
            } else {
                $authController->login();
            }
        } else {
            header('Location: ?controller=auth&action=login');
            exit;
        }
    } elseif ($controller === 'login') {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $authController->processLogin();
        } else {
            $authController->login();
        }
    } else {
        $authController->login();
    }
    exit;
}

// 2. Kiem tra vai tro hop le (admin, teacher, student)
if (!in_array($role, ['admin', 'teacher', 'student'], true)) {
    require_once APP_ROOT . '/app/controllers/AuthController.php';
    (new AuthController())->logout();
    exit;
}

// 3. Dang xuat
if ($controller === 'logout' || ($controller === 'auth' && $action === 'logout')) {
    require_once APP_ROOT . '/app/controllers/AuthController.php';
    (new AuthController())->logout();
    exit;
}

// Da dang nhap ma vao login -> chuyen huong theo vai tro
if ($controller === 'login' || $controller === 'auth') {
    header('Location: ' . ($role === 'student' ? '?controller=report&action=myGrades' : '?controller=home'));
    exit;
}

// Helper tu choi truy cap khi khong du quyen
function denyAccess($message = 'Bạn không có quyền truy cập chức năng này!')
{
    $_SESSION['flash_error'] = $message;
    $target = ($_SESSION['user_role'] ?? '') === 'student'
        ? '?controller=report&action=myGrades'
        : '?controller=home';
    header('Location: ' . $target);
    exit;
}

// 4. Phan luong cho SINH VIEN (chi xem bang diem ca nhan & test RBAC)
if ($role === 'student') {
    require_once APP_ROOT . '/app/controllers/ReportController.php';
    $reportController = new ReportController();
    if ($controller === 'report' && $action === 'testRbac') {
        $reportController->testRbac();
    } else {
        $reportController->myGrades();
    }
    exit;
}

// 5. Phan luong cho ADMIN & TEACHER
if ($controller === 'home' || empty($controller)) {
    require_once APP_ROOT . '/app/controllers/HomeController.php';
    (new HomeController())->index();
}
// --- QUAN LY SINH VIEN ---
elseif ($controller === 'student' && ($action === 'index' || empty($action))) {
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    (new StudentController())->index();
} elseif ($controller === 'addStudent' || ($controller === 'student' && $action === 'add')) {
    if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được thêm sinh viên!');
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    $c = new StudentController();
    $_SERVER['REQUEST_METHOD'] === 'POST' ? $c->store() : $c->add();
} elseif ($controller === 'editStudent' || ($controller === 'student' && $action === 'edit')) {
    if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được chỉnh sửa sinh viên!');
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    $c = new StudentController();
    $_SERVER['REQUEST_METHOD'] === 'POST' ? $c->update($id) : $c->edit($id);
} elseif ($controller === 'deleteStudent' || ($controller === 'student' && $action === 'delete')) {
    if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được xóa sinh viên!');
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    (new StudentController())->delete($id);
}
// --- QUAN LY MON HOC ---
elseif ($controller === 'subject' && ($action === 'index' || empty($action))) {
    require_once APP_ROOT . '/app/controllers/SubjectController.php';
    (new SubjectController())->index();
} elseif ($controller === 'addSubject' || ($controller === 'subject' && $action === 'add')) {
    if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được thêm môn học!');
    require_once APP_ROOT . '/app/controllers/SubjectController.php';
    $c = new SubjectController();
    ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_create'])) ? $c->store() : $c->add();
} elseif ($controller === 'editSubject' || ($controller === 'subject' && $action === 'edit')) {
    if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được sửa môn học!');
    require_once APP_ROOT . '/app/controllers/SubjectController.php';
    $c = new SubjectController();
    ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_update'])) ? $c->update($id) : $c->edit($id);
} elseif ($controller === 'deleteSubject' || ($controller === 'subject' && $action === 'delete')) {
    if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được xóa môn học!');
    require_once APP_ROOT . '/app/controllers/SubjectController.php';
    (new SubjectController())->delete($id);
}
// --- QUAN LY DIEM ---
elseif ($controller === 'grade' && ($action === 'index' || empty($action))) {
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    (new GradeController())->index();
} elseif ($controller === 'addGrade' || ($controller === 'grade' && $action === 'add')) {
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    $c = new GradeController();
    ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_create'])) ? $c->store() : $c->add();
} elseif ($controller === 'editGrade' || ($controller === 'grade' && $action === 'edit')) {
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    $c = new GradeController();
    ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_update'])) ? $c->update($id) : $c->edit($id);
} elseif ($controller === 'deleteGrade' || ($controller === 'grade' && $action === 'delete')) {
    if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được xóa bản ghi điểm!');
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    (new GradeController())->delete($id);
}
// --- BAO CAO, TRANSACTION & PHAN QUYEN HQTCSDL ---
elseif ($controller === 'report') {
    require_once APP_ROOT . '/app/controllers/ReportController.php';
    $c = new ReportController();
    switch ($action) {
        case 'transferClass':
            if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được chuyển lớp sinh viên!');
            $c->transferClass();
            break;
        case 'registerStudent':
            if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được đăng ký sinh viên kèm tài khoản!');
            $c->registerStudent();
            break;
        case 'batchImportGrades':
            $c->batchImportGrades();
            break;
        case 'lockSemester':
            if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được chốt & khóa điểm học kỳ!');
            $c->lockSemester();
            break;
        case 'assignTeacher':
            if ($role !== 'admin') denyAccess('Chỉ Quản trị viên mới được phân công giảng dạy!');
            $c->assignTeacher();
            break;
        case 'testRbac':
            $c->testRbac();
            break;
        default:
            $c->index();
            break;
    }
} else {
    require_once APP_ROOT . '/app/controllers/HomeController.php';
    (new HomeController())->index();
}
