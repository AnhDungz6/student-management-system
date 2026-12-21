<?php
require_once APP_ROOT . '/app/services/UserService.php';
require_once APP_ROOT . '/app/services/GradeService.php';
require_once APP_ROOT . '/app/services/ReportService.php';

class ProfileController
{
    public function index()
    {
        $role         = $_SESSION['user_role'] ?? 'student';
        $userId       = (int)($_SESSION['user_id'] ?? 0);
        $reportService = new ReportService();
        $activeDbUser  = $reportService->getActiveDbUser();

        $studentProfile = null;
        if ($role === 'student') {
            $portalData     = (new GradeService())->getStudentPortalData($userId);
            $studentProfile = $portalData['profile'];
        }

        $flashSuccess = $_SESSION['flash_success'] ?? null;
        $flashError   = $_SESSION['flash_error'] ?? null;
        unset($_SESSION['flash_success'], $_SESSION['flash_error']);

        include APP_ROOT . '/app/views/profile/index.php';
    }

    public function changePassword()
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $current = $_POST['current_password'] ?? '';
            $newPass = $_POST['new_password'] ?? '';
            $confirm = $_POST['confirm_password'] ?? '';

            if ($newPass !== $confirm) {
                $_SESSION['flash_error'] = 'Mật khẩu xác nhận không khớp với mật khẩu mới!';
            } else {
                $res = (new UserService())->changePassword(
                    (int)($_SESSION['user_id'] ?? 0),
                    $_SESSION['user_email'] ?? '',
                    $current,
                    $newPass
                );
                if ($res['success']) {
                    $_SESSION['flash_success'] = $res['message'];
                } else {
                    $_SESSION['flash_error'] = $res['message'];
                }
            }
        }
        header('Location: ?controller=profile&action=index#change-password');
        exit;
    }
}
