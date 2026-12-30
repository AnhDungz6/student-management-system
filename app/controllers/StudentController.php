<?php

require_once APP_ROOT . '/app/services/StudentService.php';

class StudentController
{
    public function index()
    {
        $role           = $_SESSION['user_role'] ?? 'admin';
        $teacherId      = $_SESSION['teacher_id'] ?? null;
        $studentService = new StudentService();
        $keyword        = trim($_GET['keyword'] ?? '');
        $classId        = (int)($_GET['class_id'] ?? 0);

        $classes     = $studentService->getAllClasses($role, $teacherId);
        $studentRows = $studentService->searchStudents($keyword, $classId, $role, $teacherId);

        $students = [];
        foreach ($studentRows as $row) {
            $students[] = new Student(
                $row['id'],
                $row['student_code'],
                $row['full_name'],
                $row['email'],
                $row['phone'],
                $row['class_id'],
                $row['date_of_birth'],
                $row['gender'],
                $row['class_code'] ?? null
            );
        }

        $flashSuccess = $_SESSION['flash_success'] ?? null;
        $flashError   = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_success'], $_SESSION['flash_error']);

        include APP_ROOT . '/app/views/student/index.php';
    }

    public function transferClass()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $studentId  = (int)($_POST['student_id'] ?? 0);
            $newClassId = (int)($_POST['new_class_id'] ?? 0);
            try {
                (new StudentService())->transferStudentClass($studentId, $newClassId, $_SESSION['user_email'] ?? 'admin');
                $_SESSION['flash_success'] = 'Chuyển lớp sinh viên thành công!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Không thể chuyển lớp: ' . DbConnection::cleanSqlMessage($e);
            }
        }
        header('Location: ?controller=student&action=index');
        exit;
    }

    public function registerWithAccount()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            try {
                (new StudentService())->registerStudentWithAccount(
                    $_POST['student_code'] ?? '',
                    $_POST['full_name'] ?? '',
                    $_POST['email'] ?? '',
                    $_POST['password'] ?? 'student123',
                    $_POST['phone'] ?? '',
                    (int)($_POST['class_id'] ?? 0),
                    $_POST['date_of_birth'] ?? null,
                    $_POST['gender'] ?? 'Nam',
                    $_SESSION['user_email'] ?? 'admin'
                );
                $_SESSION['flash_success'] = 'Tiếp nhận sinh viên mới và cấp tài khoản thành công!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Không thể tiếp nhận sinh viên: ' . DbConnection::cleanSqlMessage($e);
            }
        }
        header('Location: ?controller=student&action=index');
        exit;
    }

    public function add()
    {
        $classes = (new StudentService())->getAllClasses();
        include_once APP_ROOT . '/app/views/student/add.php';
    }

    public function store()
    {
        $student_code  = strtoupper(trim($_POST['student_code'] ?? ''));
        $full_name     = trim($_POST['full_name'] ?? '');
        $email         = trim($_POST['email'] ?? '');
        $phone         = trim($_POST['phone'] ?? '');
        $classId       = (int)($_POST['class_id'] ?? 0);
        $date_of_birth = trim($_POST['date_of_birth'] ?? '');
        $gender        = trim($_POST['gender'] ?? '');

        if ($student_code === '' || $full_name === '') {
            echo '<script>alert("Vui lòng nhập đầy đủ mã sinh viên và họ tên!"); history.back();</script>';
            exit;
        }

        $studentService = new StudentService();

        if (!in_array($classId, array_map('intval', array_column($studentService->getAllClasses(), 'id')), true)) {
            $_SESSION['flash_error'] = 'Vui lòng chọn lớp hành chính có trong danh sách.';
            header('Location: ?controller=student&action=index');
            exit;
        }

        if ($studentService->studentCodeExists($student_code)) {
            echo '<script>alert("Mã sinh viên đã tồn tại!"); history.back();</script>';
            exit;
        }

        $student = new Student(null, $student_code, $full_name, $email, $phone, $classId, $date_of_birth, $gender);
        $studentService->addStudent($student);

        header('Location: ?controller=student&action=index');
        exit;
    }

    public function edit($id)
    {
        if (empty($id)) {
            echo 'ID sinh viên không hợp lệ!';
            return;
        }

        $studentService = new StudentService();
        $student = $studentService->getStudentById($id);

        if ($student == null) {
            echo 'Không tìm thấy sinh viên!';
            return;
        }

        $classes = $studentService->getAllClasses();
        include APP_ROOT . '/app/views/student/edit.php';
    }

    public function update($id)
    {
        $student_code  = strtoupper(trim($_POST['student_code'] ?? ''));
        $full_name     = trim($_POST['full_name'] ?? '');
        $email         = trim($_POST['email'] ?? '');
        $phone         = trim($_POST['phone'] ?? '');
        $classId       = (int)($_POST['class_id'] ?? 0);
        $date_of_birth = trim($_POST['date_of_birth'] ?? '');
        $gender        = trim($_POST['gender'] ?? '');

        if (empty($id) || $student_code === '' || $full_name === '') {
            header('Location: ?controller=student&action=index');
            exit;
        }

        $studentService = new StudentService();

        if (!in_array($classId, array_map('intval', array_column($studentService->getAllClasses(), 'id')), true)) {
            $_SESSION['flash_error'] = 'Vui lòng chọn lớp hành chính có trong danh sách.';
            header('Location: ?controller=student&action=index');
            exit;
        }

        if ($studentService->studentCodeExists($student_code, $id)) {
            echo '<script>alert("Mã sinh viên đã tồn tại!"); history.back();</script>';
            exit;
        }

        $student = new Student($id, $student_code, $full_name, $email, $phone, $classId, $date_of_birth, $gender);
        $studentService->updateStudent($student);

        header('Location: ?controller=student&action=index');
        exit;
    }

    public function delete($id)
    {
        if (empty($id)) {
            header('Location: ?controller=student&action=index');
            exit;
        }

        $studentService = new StudentService();

        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            try {
                $studentService->deleteStudent($id);
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Không thể xóa sinh viên: ' . DbConnection::cleanSqlMessage($e);
            }
            header('Location: ?controller=student&action=index');
            exit;
        }

        $student = $studentService->getStudentById($id);
        if ($student == null) {
            header('Location: ?controller=student&action=index');
            exit;
        }

        include APP_ROOT . '/app/views/student/delete.php';
    }
}
