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

        $activeDbUser  = $reportService->getActiveDbUser();
        $classes       = $reportService->getAllClasses($role, $teacherId);
        $teachers      = ($role === 'admin') ? $reportService->getAllTeachers() : [];
        $subjects      = $subjectService->getAllSubjects($role, $teacherId);
        $students      = ($role === 'teacher')
            ? $studentService->searchStudents('', 0, 'teacher', $teacherId)
            : $studentService->getAllStudents();
        $gpaRanking    = $reportService->getGpaRanking($selectedClassId, $role, $teacherId);
        $classReports  = $reportService->getClassReport($selectedClassId, $selectedSemester, $role, $teacherId);
        $subjectStats  = $reportService->getSubjectStatistics();
        $assignments   = $reportService->getTeachingAssignments($role, $teacherId);

        $auditLogs = [];
        if (($_SESSION['user_role'] ?? '') === 'admin') {
            try {
                $auditLogs = $reportService->getAuditLogs(25);
            } catch (PDOException $e) {
                $auditLogs = [];
            }
        }

        $flashSuccess = $_SESSION['flash_success'] ?? null;
        $flashError   = $_SESSION['flash_error'] ?? null;
        $rbacResult   = $_SESSION['rbac_result'] ?? null;
        unset($_SESSION['flash_success'], $_SESSION['flash_error'], $_SESSION['rbac_result']);

        include APP_ROOT . '/app/views/report/index.php';
    }

    public function myGrades()
    {
        $gradeService  = new GradeService();
        $reportService = new ReportService();

        $userId       = (int)($_SESSION['user_id'] ?? 0);
        $activeDbUser = $reportService->getActiveDbUser();
        $portalData   = $gradeService->getStudentPortalData($userId);
        $studentInfo  = $portalData['profile'];
        $transcript   = $portalData['transcript'];

        $flashError = $_SESSION['flash_error'] ?? null;
        $rbacResult = $_SESSION['rbac_result'] ?? null;
        unset($_SESSION['flash_error'], $_SESSION['rbac_result']);

        include APP_ROOT . '/app/views/report/my_grades.php';
    }

    // [TV1 - Transaction] Chuyen lop sinh vien
    public function transferClass()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $studentId  = (int)($_POST['student_id'] ?? 0);
            $newClassId = (int)($_POST['new_class_id'] ?? 0);
            try {
                (new StudentService())->transferStudentClass($studentId, $newClassId, $_SESSION['user_email'] ?? 'admin');
                $_SESSION['flash_success'] = 'Chuyển lớp thành công (Transaction COMMIT & Trigger đã cập nhật sĩ số + ghi Audit Log)!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Transaction ROLLBACK: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }

    // [TV5 - Transaction] Dang ky sinh vien kem tao tai khoan dang nhap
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
                $_SESSION['flash_success'] = 'Đăng ký sinh viên + tài khoản thành công (Transaction COMMIT đồng bộ 3 bảng users, students, audit_logs)!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Transaction ROLLBACK: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }

    // [TV3 - Transaction] Nhap diem hang loat (kiem tra phan cong GV theo hoc ky)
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
                $_SESSION['flash_success'] = 'Nhập điểm hàng loạt thành công (Transaction COMMIT)!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Transaction ROLLBACK: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }

    // [TV4 - Transaction] Chot & khoa diem hoc ky
    public function lockSemester()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $semester = trim($_POST['semester'] ?? '2025-1');
            try {
                (new GradeService())->lockSemesterGrades($semester, $_SESSION['user_email'] ?? 'admin');
                $_SESSION['flash_success'] = "Đã chốt & khóa toàn bộ điểm học kỳ {$semester} (Transaction COMMIT)!";
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Transaction ROLLBACK: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }

    // [TV2 - SP] Phan cong giang vien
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
                $_SESSION['flash_success'] = 'Phân công giảng dạy thành công (sp_assign_teacher_subject)!';
            } catch (PDOException $e) {
                $_SESSION['flash_error'] = 'Lỗi phân công: ' . ($e->errorInfo[2] ?? $e->getMessage());
            }
        }
        header('Location: ?controller=report&action=index#tab-ops');
        exit;
    }

    // Demo kiem thu phan quyen RBAC tren tang MySQL/MariaDB
    public function testRbac()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $probe = $_POST['probe'] ?? 'read_users';
            $_SESSION['rbac_result'] = (new ReportService())->runRbacProbe($probe);
        }
        $target = (($_SESSION['user_role'] ?? '') === 'student')
            ? '?controller=report&action=myGrades'
            : '?controller=report&action=index#tab-rbac';
        header('Location: ' . $target);
        exit;
    }
}
