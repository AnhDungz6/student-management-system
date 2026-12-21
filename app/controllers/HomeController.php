<?php
require_once APP_ROOT . '/app/services/StudentService.php';
require_once APP_ROOT . '/app/services/SubjectService.php';
require_once APP_ROOT . '/app/services/GradeService.php';
require_once APP_ROOT . '/app/services/ReportService.php';

class HomeController
{
    public function index()
    {
        $role       = $_SESSION['user_role'] ?? 'admin';
        $teacherId  = $_SESSION['teacher_id'] ?? null;
        $userId     = (int)($_SESSION['user_id'] ?? 0);
        $flashError = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_error']);

        // --- 1. STUDENT DASHBOARD ---
        if ($role === 'student') {
            $gradeService = new GradeService();
            $portalData   = $gradeService->getStudentPortalData($userId);
            $studentInfo  = $portalData['profile'];
            $transcript   = $portalData['transcript'];

            // Tinh xep loai hoc luc & du lieu bieu do theo hoc ky / dat-truot
            $gpa = (float)($studentInfo['gpa'] ?? 0);
            $academicRank = 'Chưa có điểm';
            if (count($transcript) > 0) {
                if ($gpa >= 9.0) $academicRank = 'Xuất sắc';
                elseif ($gpa >= 8.0) $academicRank = 'Giỏi';
                elseif ($gpa >= 6.5) $academicRank = 'Khá';
                elseif ($gpa >= 5.0) $academicRank = 'Trung bình';
                else $academicRank = 'Yếu';
            }

            $passedCount = 0;
            $failedCount = 0;
            $semMap      = [];
            foreach ($transcript as $row) {
                if ((float)$row['score'] >= 4.0) $passedCount++;
                else $failedCount++;

                $sem = $row['semester'] ?? '2025-1';
                if (!isset($semMap[$sem])) {
                    $semMap[$sem] = ['weighted' => 0, 'credits' => 0];
                }
                $semMap[$sem]['weighted'] += (float)$row['score'] * (int)$row['credits'];
                $semMap[$sem]['credits']  += (int)$row['credits'];
            }
            ksort($semMap);
            $semesterLabels = array_keys($semMap);
            $semesterGpas   = [];
            foreach ($semMap as $d) {
                $semesterGpas[] = $d['credits'] > 0 ? round($d['weighted'] / $d['credits'], 2) : 0;
            }

            include APP_ROOT . '/app/views/home/index.php';
            return;
        }

        // --- 2. TEACHER DASHBOARD ---
        $studentService = new StudentService();
        $subjectService = new SubjectService();
        $reportService  = new ReportService();

        if ($role === 'teacher') {
            $classes     = $reportService->getAllClasses('teacher', $teacherId);
            $subjects    = $subjectService->getAllSubjects('teacher', $teacherId);
            $students    = $studentService->searchStudents('', 0, 'teacher', $teacherId);
            $assignments = $reportService->getTeachingAssignments('teacher', $teacherId);

            include APP_ROOT . '/app/views/home/index.php';
            return;
        }

        // --- 3. ADMIN DASHBOARD ---
        $students     = $studentService->getAllStudents();
        $teachers     = $reportService->getAllTeachers();
        $classes      = $reportService->getAllClasses('admin');
        $subjects     = $subjectService->getAllSubjects('admin');
        $gpaRanking   = $reportService->getGpaRanking(0, 'admin');
        $subjectStats = $reportService->getSubjectStatistics('admin');
        $recentLogs   = $reportService->getAuditLogs(6);

        // Phan bo xep loai hoc luc cho bieu do Doughnut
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

        include APP_ROOT . '/app/views/home/index.php';
    }
}
