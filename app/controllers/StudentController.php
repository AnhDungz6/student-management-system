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

        $classes     = $studentService->getAllClasses();
        $studentRows = $studentService->searchStudents($keyword, $classId, $role, $teacherId);

        // Chuyen ve mang Student de tuong thich view cu, dong thoi giu $studentRows co GPA & tin chi
        $students = [];
        foreach ($studentRows as $row) {
            $students[] = new Student(
                $row['id'],
                $row['student_code'],
                $row['full_name'],
                $row['email'],
                $row['phone'],
                $row['class_code'] ?? '',
                $row['date_of_birth'],
                $row['gender']
            );
        }

        include APP_ROOT . '/app/views/student/index.php';
    }

    public function add()
    {
        include_once APP_ROOT . '/app/views/student/add.php';
    }

    public function store()
    {
        $student_code  = strtoupper(trim($_POST['student_code'] ?? ''));
        $full_name     = trim($_POST['full_name'] ?? '');
        $email         = trim($_POST['email'] ?? '');
        $phone         = trim($_POST['phone'] ?? '');
        $class_name    = trim($_POST['class_name'] ?? '');
        $date_of_birth = trim($_POST['date_of_birth'] ?? '');
        $gender        = trim($_POST['gender'] ?? '');

        if ($student_code === '' || $full_name === '') {
            echo '<script>alert("Vui lòng nhập đầy đủ mã sinh viên và họ tên!"); history.back();</script>';
            exit;
        }

        $studentService = new StudentService();

        if ($studentService->studentCodeExists($student_code)) {
            echo '<script>alert("Mã sinh viên đã tồn tại!"); history.back();</script>';
            exit;
        }

        $student = new Student(null, $student_code, $full_name, $email, $phone, $class_name, $date_of_birth, $gender);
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

        include APP_ROOT . '/app/views/student/edit.php';
    }

    public function update($id)
    {
        $student_code  = strtoupper(trim($_POST['student_code'] ?? ''));
        $full_name     = trim($_POST['full_name'] ?? '');
        $email         = trim($_POST['email'] ?? '');
        $phone         = trim($_POST['phone'] ?? '');
        $class_name    = trim($_POST['class_name'] ?? '');
        $date_of_birth = trim($_POST['date_of_birth'] ?? '');
        $gender        = trim($_POST['gender'] ?? '');

        if (empty($id) || $student_code === '' || $full_name === '') {
            header('Location: ?controller=student&action=index');
            exit;
        }

        $studentService = new StudentService();

        if ($studentService->studentCodeExists($student_code, $id)) {
            echo '<script>alert("Mã sinh viên đã tồn tại!"); history.back();</script>';
            exit;
        }

        $student = new Student($id, $student_code, $full_name, $email, $phone, $class_name, $date_of_birth, $gender);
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
                $_SESSION['flash_error'] = 'Không thể xóa sinh viên: ' . $e->getMessage();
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
