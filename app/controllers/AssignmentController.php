<?php
foreach (['Section','Report','Subject','Grade'] as $name) {
    require_once APP_ROOT . "/app/services/{$name}Service.php";
}

class AssignmentController
{
    public function index()
    {
        $role = $_SESSION['user_role'];
        $admin = $role === 'admin';
        $service = new SectionService();
        $register = $role === 'student' && ($_GET['action'] ?? '') === 'registration';
        $catalog = $register ? $service->catalog() : [];
        $windows = $admin ? $service->registrationTerms() : [];
        $sections = $service->all();
        $current = $role === 'student' ? null : $service->find((int)($_GET['section'] ?? 0));
        $id = (int)($current['id'] ?? 0);
        $canEdit = $admin && $current && $current['status'] === 'open';
        $roster = $id && $role !== 'student' ? $service->roster($id) : [];
        $staff = [];
        if ($admin) {
            $reports = new ReportService();
            $teachers = $reports->getAllTeachers();
            $subjects = (new SubjectService())->getAllSubjects('admin');
            $terms = (new GradeService())->getAvailableSemesters(true);
            $students = $canEdit ? $service->eligibleStudents($id) : [];
            foreach ($reports->getTeachingAssignments() as $row) $staff[$row['section_id']][] = $row;
        }
        $_SESSION['section_csrf'] ??= bin2hex(random_bytes(32));
        $token = $_SESSION['section_csrf'];
        $flashError = $_SESSION['flash_error'] ?? '';
        $flashSuccess = $_SESSION['flash_success'] ?? '';
        unset($_SESSION['flash_error'],$_SESSION['flash_success']);
        include APP_ROOT . '/app/views/assignment/index.php';
    }

    public function change($action)
    {
        $self = in_array($action, ['register','cancel'], true);
        if ($_SESSION['user_role'] !== ($self ? 'student' : 'admin') || empty($_SESSION['section_csrf']) ||
            !hash_equals($_SESSION['section_csrf'], (string)($_POST['csrf'] ?? ''))) denyAccess();

        $id = (int)($_POST['section_id'] ?? 0);
        $service = new SectionService();
        try {
            if ($self) {
                $service->registerSelf($id, $action === 'cancel');
                $message = $action === 'cancel' ? 'Đã hủy đăng ký lớp học phần.' : 'Đăng ký lớp học phần thành công.';
            } elseif ($action === 'window') {
                $service->setRegistration((int)($_POST['term'] ?? 0), ($_POST['enabled'] ?? '') === '1');
                $message = 'Đã cập nhật đợt đăng ký.';
                $id = 0;
            } elseif ($action === 'create') {
                $id = $service->create($_POST['code'] ?? '', (int)($_POST['subject_id'] ?? 0),
                    trim($_POST['semester'] ?? ''), (int)($_POST['capacity'] ?? 0));
                $message = 'Đã mở lớp học phần. Bạn có thể phân công giảng viên và xếp sinh viên vào lớp.';
            } else {
                $section = $service->find($id);
                if (!$section || $section['status'] !== 'open') throw new InvalidArgumentException('Lớp học phần không tồn tại hoặc đã khóa.');
                switch ($action) {
                    case 'store':
                        (new SubjectService())->assignTeacherSubject((int)$_POST['teacher_id'],$section['subject_id'],$id,$section['semester']);
                        $message = 'Đã phân công giảng viên.';
                        break;
                    case 'delete':
                        (new ReportService())->deleteAssignment((int)$_POST['assignment_id'],$id);
                        $message = 'Đã hủy phân công.';
                        break;
                    case 'enroll':
                    case 'withdraw':
                        $service->changeRoster($id,(int)$_POST['student_id'],$action === 'withdraw');
                        $message = 'Đã cập nhật danh sách sinh viên.';
                        break;
                    default: denyAccess();
                }
            }
            $_SESSION['flash_success'] = $message;
        } catch (InvalidArgumentException $e) {
            $_SESSION['flash_error'] = $e->getMessage();
        } catch (PDOException $e) {
            $_SESSION['flash_error'] = in_array((int)($e->errorInfo[1] ?? 0),[2601,2627])
                ? 'Mã lớp hoặc phân công đã tồn tại.' : DbConnection::cleanSqlMessage($e);
        }
        header('Location: ?controller=assignment'.($self ? '&action=registration' : '&section='.$id));
        exit;
    }
}
