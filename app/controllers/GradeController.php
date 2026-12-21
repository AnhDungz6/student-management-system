<?php
require_once APP_ROOT . '/app/services/GradeService.php';
require_once APP_ROOT . '/app/services/SubjectService.php';
require_once APP_ROOT . '/app/services/StudentService.php';

class GradeController
{
    public function index()
    {
        $role           = $_SESSION['user_role'] ?? 'admin';
        $teacherId      = $_SESSION['teacher_id'] ?? null;
        $gradeService   = new GradeService();
        $subjectService = new SubjectService();
        $studentService = new StudentService();

        $selectedClass    = trim($_GET['class'] ?? '');
        $selectedSubject  = (int)($_GET['subject_id'] ?? 0);
        $selectedSemester = trim($_GET['semester'] ?? '');
        $selectedStatus   = trim($_GET['status'] ?? '');
        $keyword          = trim($_GET['keyword'] ?? '');

        $classes      = $gradeService->getAllClasses($role, $teacherId);
        $subjects     = $subjectService->getAllSubjects($role, $teacherId);
        $semesters    = $gradeService->getAvailableSemesters();
        $gradeDetails = $gradeService->getGradeDetails($selectedClass, $selectedSubject, $role, $teacherId, $selectedSemester, $selectedStatus, $keyword);

        // Danh sach sinh vien theo lop de phuc vu bang nhap diem hang loat
        $studentRows = $studentService->searchStudents('', 0, $role, $teacherId);
        $studentsByClass = [];
        foreach ($studentRows as $sv) {
            $cls = $sv['class_code'] ?? '';
            if ($cls !== '') {
                $studentsByClass[$cls][] = [
                    'code' => $sv['student_code'],
                    'name' => $sv['full_name'],
                ];
            }
        }

        $flashSuccess = $_SESSION['flash_success'] ?? null;
        $flashError   = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_success'], $_SESSION['flash_error']);

        include APP_ROOT . '/app/views/grade/index.php';
    }

    // Nhap diem hang loat dang bang: chuyen mang scores[MaSV] -> chuoi "SV001:8.5;SV002:9.0" goi Transaction sp_tx_batch_import_grades
    public function batchImport()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $subjectId = (int)($_POST['subject_id'] ?? 0);
            $semester  = trim($_POST['semester'] ?? '2025-1') ?: '2025-1';
            $scores    = $_POST['scores'] ?? [];

            $pairs = [];
            if (is_array($scores)) {
                foreach ($scores as $code => $val) {
                    $val = trim((string)$val);
                    if ($val !== '') {
                        $pairs[] = strtoupper(trim((string)$code)) . ':' . $val;
                    }
                }
            }

            if (empty($pairs)) {
                $_SESSION['flash_error'] = 'Vui lòng nhập điểm cho ít nhất một sinh viên trong bảng!';
            } else {
                $payload = implode(';', $pairs);
                try {
                    (new GradeService())->batchImportGrades(
                        $subjectId,
                        $semester,
                        $payload,
                        $_SESSION['user_email'] ?? 'admin',
                        $_SESSION['user_role'] ?? 'admin',
                        $_SESSION['teacher_id'] ?? null
                    );
                    $_SESSION['flash_success'] = 'Đã lưu bảng điểm hàng loạt (' . count($pairs) . ' sinh viên) thành công!';
                } catch (PDOException $e) {
                    $_SESSION['flash_error'] = 'Không thể lưu bảng điểm: ' . ($e->errorInfo[2] ?? $e->getMessage());
                }
            }
        }
        header('Location: ?controller=grade&action=index');
        exit;
    }

    public function lockSemester()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $semester = trim($_POST['semester'] ?? '2025-1');
            try {
                (new GradeService())->lockSemesterGrades($semester, $_SESSION['user_email'] ?? 'admin');
                $_SESSION['flash_success'] = "Đã chốt và khóa toàn bộ sổ điểm học kỳ {$semester}!";
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Không thể khóa sổ điểm: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=grade&action=index');
        exit;
    }

    public function add()
    {
        $studentCode  = '';
        $subjectCode  = '';
        $semester     = '2025-1';
        $scoreInput   = '';
        $errorMessage = null;
        include_once APP_ROOT . '/app/views/grade/add.php';
    }

    public function store()
    {
        $studentCode  = strtoupper(trim($_POST['student_code'] ?? ''));
        $subjectCode  = strtoupper(trim($_POST['subject_code'] ?? ''));
        $semester     = trim($_POST['semester'] ?? '2025-1') ?: '2025-1';
        $scoreInput   = $_POST['score'] ?? null;
        $score        = is_numeric($scoreInput) ? (float)$scoreInput : -1;
        $gradeService = new GradeService();
        $student      = $studentCode !== '' ? $gradeService->getStudentByCode($studentCode) : null;
        $subject      = $subjectCode !== '' ? $gradeService->getSubjectByCode($subjectCode) : null;

        if ($student === null) {
            $errorMessage = 'Mã sinh viên không tồn tại. Vui lòng kiểm tra lại.';
        } elseif ($subject === null) {
            $errorMessage = 'Mã môn học không tồn tại trong hệ thống. Vui lòng kiểm tra lại.';
        } elseif ($score < 0 || $score > 10) {
            $errorMessage = 'Vui lòng nhập điểm từ 0 đến 10.';
        } elseif ($gradeService->hasGradeForSubject($student['id'], $subject['id'], $semester)) {
            $subjectName  = $subject['name'] ?? $subjectCode;
            $studentName  = $student['student_name'] ?? $studentCode;
            $errorMessage = 'Sinh viên ' . $studentName . ' (' . $studentCode . ') đã có điểm môn "' . $subjectName . '" trong học kỳ ' . $semester . '. Vui lòng chỉnh sửa điểm hiện có!';
        } else {
            try {
                $grade = new Grade(null, $student['id'], $subject['id'], $score, null, null, null, null, null, $semester);
                $gradeService->addGrade($grade);
                $_SESSION['flash_success'] = 'Thêm điểm thành công!';
                header('Location: ?controller=grade&action=index');
                exit;
            } catch (PDOException $e) {
                $errorMessage = $e->errorInfo[2] ?? 'Không thể lưu điểm. Vui lòng kiểm tra lại quyền và dữ liệu nhập!';
            }
        }

        include APP_ROOT . '/app/views/grade/add.php';
    }

    public function edit($id)
    {
        if (empty($id)) {
            echo 'ID điểm không hợp lệ!';
            return;
        }

        $gradeService = new GradeService();
        $grade        = $gradeService->getGradeById($id);

        if ($grade == null) {
            echo 'Không tìm thấy bản ghi điểm!';
            return;
        }

        if (($_SESSION['user_role'] ?? '') === 'teacher' && !$gradeService->canTeacherAccessGrade($id, $_SESSION['teacher_id'] ?? null)) {
            $_SESSION['flash_error'] = 'Bạn không được phân công giảng dạy môn học cho lớp của sinh viên này!';
            header('Location: ?controller=grade&action=index');
            exit;
        }

        $studentCode  = $grade->getStudentCode();
        $subjectCode  = $grade->getSubjectCode();
        $semester     = $grade->getSemester();
        $scoreInput   = $grade->getScore();
        $errorMessage = null;
        include APP_ROOT . '/app/views/grade/edit.php';
    }

    public function update($id)
    {
        $studentCode  = strtoupper(trim($_POST['student_code'] ?? ''));
        $subjectCode  = strtoupper(trim($_POST['subject_code'] ?? ''));
        $semester     = trim($_POST['semester'] ?? '2025-1') ?: '2025-1';
        $scoreInput   = $_POST['score'] ?? null;
        $score        = is_numeric($scoreInput) ? (float)$scoreInput : -1;
        $gradeService = new GradeService();
        $student      = $studentCode !== '' ? $gradeService->getStudentByCode($studentCode) : null;
        $subject      = $subjectCode !== '' ? $gradeService->getSubjectByCode($subjectCode) : null;

        $grade = $gradeService->getGradeById($id);
        if ($grade === null) {
            echo 'Không tìm thấy điểm!';
            return;
        }

        if (($_SESSION['user_role'] ?? '') === 'teacher' && !$gradeService->canTeacherAccessGrade($id, $_SESSION['teacher_id'] ?? null)) {
            $_SESSION['flash_error'] = 'Bạn không được phân công giảng dạy môn học cho lớp của sinh viên này!';
            header('Location: ?controller=grade&action=index');
            exit;
        }

        if ($student === null) {
            $errorMessage = 'Mã sinh viên không tồn tại. Vui lòng kiểm tra lại.';
        } elseif ($subject === null) {
            $errorMessage = 'Mã môn học không tồn tại trong hệ thống. Vui lòng kiểm tra lại.';
        } elseif ($score < 0 || $score > 10) {
            $errorMessage = 'Vui lòng nhập điểm từ 0 đến 10.';
        } elseif ($gradeService->hasGradeForSubject($student['id'], $subject['id'], $semester, $id)) {
            $subjectName  = $subject['name'] ?? $subjectCode;
            $studentName  = $student['student_name'] ?? $studentCode;
            $errorMessage = 'Sinh viên ' . $studentName . ' (' . $studentCode . ') đã có điểm môn "' . $subjectName . '" trong học kỳ ' . $semester . '!';
        } else {
            try {
                $updatedGrade = new Grade($id, $student['id'], $subject['id'], $score, null, null, null, null, null, $semester);
                $gradeService->updateGrade($updatedGrade);
                $_SESSION['flash_success'] = 'Cập nhật điểm thành công!';
                header('Location: ?controller=grade&action=index');
                exit;
            } catch (PDOException $e) {
                $errorMessage = $e->errorInfo[2] ?? 'Không thể cập nhật điểm. Vui lòng kiểm tra lại!';
            }
        }

        include APP_ROOT . '/app/views/grade/edit.php';
    }

    public function delete($id)
    {
        if (empty($id)) {
            header('Location: ?controller=grade&action=index');
            exit;
        }

        $gradeService = new GradeService();

        if ($_SERVER['REQUEST_METHOD'] === 'POST' || isset($_POST['btn_confirm_delete'])) {
            $gradeService->deleteGrade($id);
            $_SESSION['flash_success'] = 'Đã xóa bản ghi điểm thành công!';
            header('Location: ?controller=grade&action=index');
            exit;
        }

        $grade = $gradeService->getGradeById($id);
        if ($grade == null) {
            header('Location: ?controller=grade&action=index');
            exit;
        }

        include APP_ROOT . '/app/views/grade/delete.php';
    }
}
