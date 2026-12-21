<?php
require_once APP_ROOT . '/app/services/StudentService.php';
require_once APP_ROOT . '/app/services/SubjectService.php';
require_once APP_ROOT . '/app/services/GradeService.php';
require_once APP_ROOT . '/app/services/ReportService.php';

class HomeController
{
    public function index()
    {
        $studentService = new StudentService();
        $subjectService = new SubjectService();
        $gradeService   = new GradeService();
        $reportService  = new ReportService();

        $students     = $studentService->getAllStudents();
        $subjects     = $subjectService->getAllSubjects();
        $grades       = $gradeService->getAllGrades();
        $activeDbUser = $reportService->getActiveDbUser();

        $flashError = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_error']);

        include APP_ROOT . '/app/views/home/index.php';
    }
}
