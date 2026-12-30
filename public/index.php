<?php

if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

require_once __DIR__ . '/../app/config/config.php';
require_once APP_ROOT . '/app/libs/DbConnection.php';

$controller = $_GET['controller'] ?? '';
$action     = $_GET['action'] ?? '';
$id         = $_GET['id'] ?? null;

if (empty($_SESSION['db_token']) || ($_SESSION['db_expires'] ?? 0) <= time()) {
    unset($_SESSION['user_id'], $_SESSION['user_role'], $_SESSION['user_email'], $_SESSION['user_name'],
          $_SESSION['teacher_id'], $_SESSION['student_id'], $_SESSION['db_token'], $_SESSION['db_expires']);
}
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

// Da dang nhap ma vao login -> chuyen huong ve trang chu
if ($controller === 'login' || $controller === 'auth') {
    header('Location: ?controller=home');
    exit;
}

function denyAccess($message = 'Bạn không có quyền truy cập chức năng này!')
{
    $_SESSION['flash_error'] = $message;
    header('Location: ?controller=home');
    exit;
}

// Cùng danh mục, phạm vi do SQL Server xác định theo phiên.
if ($controller === 'assignment' || ($controller === 'class' && $role === 'teacher')) {
    require_once APP_ROOT . '/app/controllers/AssignmentController.php';
    $sections = new AssignmentController();
    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        if ($role !== 'admin' && !($role === 'student' && in_array($action,['register','cancel'],true))) denyAccess();
        $sections->change($action);
    } else {
        $sections->index();
    }
    exit;
}

// 4. Phan luong cho SINH VIEN (Tong quan hoc tap, Bang diem ca nhan, Ho so & Doi mat khau)
if ($role === 'student') {
    if ($controller === 'home' || empty($controller)) {
        require_once APP_ROOT . '/app/controllers/HomeController.php';
        (new HomeController())->index();
    } elseif ($controller === 'report' && ($action === 'myGrades' || empty($action))) {
        require_once APP_ROOT . '/app/controllers/ReportController.php';
        (new ReportController())->myGrades();
    } elseif ($controller === 'profile') {
        require_once APP_ROOT . '/app/controllers/ProfileController.php';
        $p = new ProfileController();
        ($action === 'changePassword' && $_SERVER['REQUEST_METHOD'] === 'POST') ? $p->changePassword() : $p->index();
    } else {
        denyAccess('Sinh viên không có quyền truy cập chức năng của Giáo vụ khoa!');
    }
    exit;
}

// 5. Phan luong cho ADMIN & TEACHER
if ($controller === 'home' || empty($controller)) {
    require_once APP_ROOT . '/app/controllers/HomeController.php';
    (new HomeController())->index();
}
// --- THONG TIN CA NHAN & DOI MAT KHAU ---
elseif ($controller === 'profile') {
    require_once APP_ROOT . '/app/controllers/ProfileController.php';
    $p = new ProfileController();
    ($action === 'changePassword' && $_SERVER['REQUEST_METHOD'] === 'POST') ? $p->changePassword() : $p->index();
}
// --- QUAN LY TAI KHOAN (ADMIN ONLY) ---
elseif ($controller === 'account') {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được quản lý tài khoản hệ thống!');
    require_once APP_ROOT . '/app/controllers/AccountController.php';
    $a = new AccountController();
    if ($action === 'store') {
        $a->store();
    } elseif ($action === 'delete') {
        $a->delete($id);
    } else {
        $a->index();
    }
}
// --- QUAN LY LOP HOC (ADMIN CRUD, TEACHER CHI XEM LOP PHU TRACH) ---
elseif ($controller === 'class') {
    require_once APP_ROOT . '/app/controllers/ClassController.php';
    $cl = new ClassController();
    if ($action === 'store') {
        if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được thêm lớp hành chính!');
        $cl->store();
    } elseif ($action === 'delete') {
        if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được xóa lớp hành chính!');
        $cl->delete($id);
    } else {
        $cl->index();
    }
}
// --- NHAT KY HE THONG (ADMIN ONLY) ---
elseif ($controller === 'audit') {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được xem nhật ký hệ thống!');
    require_once APP_ROOT . '/app/controllers/AuditController.php';
    (new AuditController())->index();
}
// --- QUAN LY SINH VIEN ---
elseif ($controller === 'student' && ($action === 'index' || empty($action))) {
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    (new StudentController())->index();
} elseif ($controller === 'student' && $action === 'transferClass') {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được chuyển lớp sinh viên!');
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    (new StudentController())->transferClass();
} elseif ($controller === 'student' && $action === 'registerWithAccount') {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được tiếp nhận sinh viên kèm tài khoản!');
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    (new StudentController())->registerWithAccount();
} elseif ($controller === 'addStudent' || ($controller === 'student' && $action === 'add')) {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được thêm sinh viên!');
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    $c = new StudentController();
    $_SERVER['REQUEST_METHOD'] === 'POST' ? $c->store() : $c->add();
} elseif ($controller === 'editStudent' || ($controller === 'student' && $action === 'edit')) {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được chỉnh sửa sinh viên!');
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    $c = new StudentController();
    $_SERVER['REQUEST_METHOD'] === 'POST' ? $c->update($id) : $c->edit($id);
} elseif ($controller === 'deleteStudent' || ($controller === 'student' && $action === 'delete')) {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được xóa sinh viên!');
    require_once APP_ROOT . '/app/controllers/StudentController.php';
    (new StudentController())->delete($id);
}
// --- QUAN LY MON HOC ---
elseif ($controller === 'subject' && ($action === 'index' || empty($action))) {
    require_once APP_ROOT . '/app/controllers/SubjectController.php';
    (new SubjectController())->index();
} elseif ($controller === 'addSubject' || ($controller === 'subject' && $action === 'add')) {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được thêm môn học!');
    require_once APP_ROOT . '/app/controllers/SubjectController.php';
    $c = new SubjectController();
    ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_create'])) ? $c->store() : $c->add();
} elseif ($controller === 'editSubject' || ($controller === 'subject' && $action === 'edit')) {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được sửa môn học!');
    require_once APP_ROOT . '/app/controllers/SubjectController.php';
    $c = new SubjectController();
    ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_update'])) ? $c->update($id) : $c->edit($id);
} elseif ($controller === 'deleteSubject' || ($controller === 'subject' && $action === 'delete')) {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được xóa môn học!');
    require_once APP_ROOT . '/app/controllers/SubjectController.php';
    (new SubjectController())->delete($id);
}
// --- QUAN LY DIEM ---
elseif ($controller === 'grade' && ($action === 'index' || empty($action))) {
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    (new GradeController())->index();
} elseif ($controller === 'grade' && $action === 'batchImport') {
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    (new GradeController())->batchImport();
} elseif ($controller === 'grade' && $action === 'createSemester') {
    if ($role !== 'admin' || $_SERVER['REQUEST_METHOD'] !== 'POST') denyAccess();
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    (new GradeController())->createSemester();
} elseif ($controller === 'grade' && $action === 'lockSemester') {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được chốt & khóa điểm học kỳ!');
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    (new GradeController())->lockSemester();
} elseif ($controller === 'addGrade' || ($controller === 'grade' && $action === 'add')) {
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    $c = new GradeController();
    ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_create'])) ? $c->store() : $c->add();
} elseif ($controller === 'editGrade' || ($controller === 'grade' && $action === 'edit')) {
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    $c = new GradeController();
    ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_update'])) ? $c->update($id) : $c->edit($id);
} elseif ($controller === 'deleteGrade' || ($controller === 'grade' && $action === 'delete')) {
    if ($role !== 'admin') denyAccess('Chỉ Giáo vụ khoa mới được xóa bản ghi điểm!');
    require_once APP_ROOT . '/app/controllers/GradeController.php';
    (new GradeController())->delete($id);
}
// --- THONG KE & BAO CAO ---
elseif ($controller === 'report') {
    require_once APP_ROOT . '/app/controllers/ReportController.php';
    (new ReportController())->index();
} else {
    require_once APP_ROOT . '/app/controllers/HomeController.php';
    (new HomeController())->index();
}
