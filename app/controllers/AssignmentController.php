<?php
require_once APP_ROOT . '/app/services/ReportService.php';
require_once APP_ROOT . '/app/services/SubjectService.php';

class AssignmentController
{
    public function index()
    {
        $reportService  = new ReportService();
        $subjectService = new SubjectService();

        $assignments  = $reportService->getTeachingAssignments('admin');
        $teachers     = $reportService->getAllTeachers();
        $classes      = $reportService->getAllClasses('admin');
        $subjects     = $subjectService->getAllSubjects('admin');
        $flashSuccess = $_SESSION['flash_success'] ?? null;
        $flashError   = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_success'], $_SESSION['flash_error']);

        include APP_ROOT . '/app/views/assignment/index.php';
    }

    public function store()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            try {
                (new SubjectService())->assignTeacherSubject(
                    (int)($_POST['teacher_id'] ?? 0),
                    (int)($_POST['subject_id'] ?? 0),
                    (int)($_POST['class_id'] ?? 0),
                    trim($_POST['semester'] ?? '2025-1')
                );
                $_SESSION['flash_success'] = 'Phân công giảng dạy thành công!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Không thể phân công: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=assignment&action=index');
        exit;
    }

    public function delete($id)
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST' && !empty($id)) {
            try {
                (new ReportService())->deleteAssignment($id);
                $_SESSION['flash_success'] = 'Đã hủy phân công giảng dạy thành công!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Không thể hủy phân công: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=assignment&action=index');
        exit;
    }
}
