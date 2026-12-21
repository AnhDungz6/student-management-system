<?php
require_once APP_ROOT . '/app/services/StudentService.php';
require_once APP_ROOT . '/app/services/SubjectService.php';
require_once APP_ROOT . '/app/services/GradeService.php';
require_once APP_ROOT . '/app/services/ReportService.php';

class HomeController
{
    public function index()
    {
        $role      = $_SESSION['user_role'] ?? 'admin';
        $teacherId = $_SESSION['teacher_id'] ?? null;

        $studentService = new StudentService();
        $subjectService = new SubjectService();
        $gradeService   = new GradeService();
        $reportService  = new ReportService();

        $students     = ($role === 'teacher')
            ? $studentService->searchStudents('', 0, 'teacher', $teacherId)
            : $studentService->getAllStudents();
        $subjects     = $subjectService->getAllSubjects($role, $teacherId);
        $grades       = $gradeService->getAllGrades(null, null, $role, $teacherId);
        $activeDbUser = $reportService->getActiveDbUser();

        $flashError = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_error']);

        include APP_ROOT . '/app/views/home/index.php';
    }
}
