<?php
require_once APP_ROOT . '/app/services/GradeService.php';
require_once APP_ROOT . '/app/services/SubjectService.php';

class GradeController
{
    public function index()
    {
        $role           = $_SESSION['user_role'] ?? 'admin';
        $teacherId      = $_SESSION['teacher_id'] ?? null;
        $gradeService   = new GradeService();
        $subjectService = new SubjectService();

        $selectedClass   = trim($_GET['class'] ?? '');
        $selectedSubject = (int)($_GET['subject_id'] ?? 0);

        $classes      = $gradeService->getAllClasses($role, $teacherId);
        $subjects     = $subjectService->getAllSubjects($role, $teacherId);
        $grades       = $gradeService->getAllGrades($selectedClass, $selectedSubject, $role, $teacherId);
        $gradeDetails = $gradeService->getGradeDetails($selectedClass, $selectedSubject, $role, $teacherId);

        include APP_ROOT . '/app/views/grade/index.php';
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
