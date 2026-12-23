<?php
require_once APP_ROOT . '/app/services/ReportService.php';
require_once APP_ROOT . '/app/services/StudentService.php';
require_once APP_ROOT . '/app/services/SubjectService.php';
require_once APP_ROOT . '/app/services/GradeService.php';

class ReportController
{
    public function index()
    {
        $role           = $_SESSION['user_role'] ?? 'admin';
        $teacherId      = $_SESSION['teacher_id'] ?? null;
        $reportService  = new ReportService();
        $studentService = new StudentService();

        $selectedClassId  = (int)($_GET['class_id'] ?? 0);
        $semesters = (new GradeService())->getAvailableSemesters();
        $selectedSemester = trim($_GET['semester'] ?? '');

        $classes      = $reportService->getAllClasses($role, $teacherId);
        $students     = ($role === 'teacher')
            ? $studentService->searchStudents('', 0, 'teacher', $teacherId)
            : $studentService->getAllStudents();
        $gpaRanking   = $reportService->getGpaRanking($selectedClassId, $role, $teacherId);
        $classReports = $reportService->getClassReport($selectedClassId, $selectedSemester, $role, $teacherId);
        $subjectStats = $reportService->getSubjectStatistics($role, $teacherId, $selectedClassId, $selectedSemester);

        // Phan bo xep loai cho bieu do
        $rankCounts = [
            'Xuất sắc'   => 0,
            'Giỏi'       => 0,
            'Khá'        => 0,
            'Trung bình' => 0,
            'Yếu'        => 0,
        ];
        foreach ($gpaRanking as $r) {
            $rk = $r['academic_rank'] ?? '';
            if (isset($rankCounts[$rk])) {
                $rankCounts[$rk]++;
            }
        }

        include APP_ROOT . '/app/views/report/index.php';
    }

    public function myGrades()
    {
        $gradeService     = new GradeService();
        $userId           = (int)($_SESSION['user_id'] ?? 0);
        $selectedSemester = trim($_GET['semester'] ?? '');

        $portalData    = $gradeService->getStudentPortalData($userId);
        $studentInfo   = $portalData['profile'];
        $allTranscript = $portalData['transcript'];

        // Lay danh sach hoc ky cua sinh vien
        $semesters = [];
        foreach ($allTranscript as $r) {
            $s = $r['semester'] ?? '2025-1';
            if (!in_array($s, $semesters, true)) {
                $semesters[] = $s;
            }
        }
        rsort($semesters);

        // Loc theo hoc ky (neu co chon)
        $transcript = ($selectedSemester !== '')
            ? array_values(array_filter($allTranscript, fn($r) => ($r['semester'] ?? '') === $selectedSemester))
            : $allTranscript;

        // Tinh GPA va tong tin chi dat cho pham vi dang loc
        $weightedSum   = 0.0;
        $totalCredits  = 0;
        $passedCredits = 0;
        foreach ($transcript as $row) {
            $cr = (int)$row['credits'];
            $sc = (float)$row['score'];
            $weightedSum  += $sc * $cr;
            $totalCredits += $cr;
            if ($sc >= 4.0) {
                $passedCredits += $cr;
            }
        }
        $filteredGpa = $totalCredits > 0 ? round($weightedSum / $totalCredits, 2) : 0.00;

        $flashError = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_error']);

        include APP_ROOT . '/app/views/report/my_grades.php';
    }
}
