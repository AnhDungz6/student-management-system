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
        $subjectService = new SubjectService();

        $selectedClassId  = (int)($_GET['class_id'] ?? 0);
        $selectedSemester = trim($_GET['semester'] ?? '2025-1');

        $classes      = $reportService->getAllClasses($role, $teacherId);
        $teachers     = ($role === 'admin') ? $reportService->getAllTeachers() : [];
        $subjects     = $subjectService->getAllSubjects($role, $teacherId);
        $students     = ($role === 'teacher')
            ? $studentService->searchStudents('', 0, 'teacher', $teacherId)
            : $studentService->getAllStudents();
        $gpaRanking   = $reportService->getGpaRanking($selectedClassId, $role, $teacherId);
        $classReports = $reportService->getClassReport($selectedClassId, $selectedSemester, $role, $teacherId);
        $subjectStats = $reportService->getSubjectStatistics($role, $teacherId);
        $assignments  = $reportService->getTeachingAssignments($role, $teacherId);

        $auditLogs = [];
        if ($role === 'admin') {
            try {
                $auditLogs = $reportService->getAuditLogs(25);
            } catch (PDOException $e) {
                $auditLogs = [];
            }
        }

        $flashSuccess = $_SESSION['flash_success'] ?? null;
        $flashError   = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_success'], $_SESSION['flash_error']);

        include APP_ROOT . '/app/views/report/index.php';
    }

    public function myGrades()
    {
        $gradeService = new GradeService();
        $userId       = (int)($_SESSION['user_id'] ?? 0);
        $portalData   = $gradeService->getStudentPortalData($userId);
        $studentInfo  = $portalData['profile'];
        $transcript   = $portalData['transcript'];

        $flashError = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_error']);

        include APP_ROOT . '/app/views/report/my_grades.php';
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
                $_SESSION['flash_error'] = 'Không thể chuyển lớp: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }

    public function registerStudent()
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
                $_SESSION['flash_error'] = 'Không thể tiếp nhận sinh viên: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }

    public function batchImportGrades()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $subjectId = (int)($_POST['subject_id'] ?? 0);
            $semester  = trim($_POST['semester'] ?? '2025-1');
            $payload   = trim($_POST['payload'] ?? '');
            try {
                (new GradeService())->batchImportGrades(
                    $subjectId,
                    $semester,
                    $payload,
                    $_SESSION['user_email'] ?? 'admin',
                    $_SESSION['user_role'] ?? 'admin',
                    $_SESSION['teacher_id'] ?? null
                );
                $_SESSION['flash_success'] = 'Đã nhập điểm hàng loạt thành công!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Nhập điểm không thành công: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=report&action=index#tab-ops');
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
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }

    public function assignTeacher()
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
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }
}
