<?php
$headerTitle = $headerTitle ?? 'StudyHub';
$roleLabel   = match ($_SESSION['user_role'] ?? '') {
    'admin'   => 'Quản trị hệ thống',
    'teacher' => 'Giảng viên',
    'student' => 'Sinh viên',
    default   => 'Người dùng',
};
?>
<header class="top-header">
    <h5 class="header-title"><?= htmlspecialchars($headerTitle) ?></h5>
    <div class="header-right">
        <div class="user-info">
            <div class="text-end">
                <strong><?= htmlspecialchars($_SESSION['user_name'] ?? 'Người dùng') ?></strong>
                <p><?= $roleLabel ?></p>
            </div>
            <div class="user-icon">
                <i class="bi bi-person-fill"></i>
            </div>
            <a href="?controller=auth&action=logout"
               class="header-button text-danger text-decoration-none d-flex align-items-center justify-content-center ms-2"
               title="Đăng xuất"
               onclick="return confirm('Bạn có chắc chắn muốn đăng xuất?')">
                <i class="bi bi-box-arrow-right fs-5"></i>
            </a>
        </div>
    </div>
</header>
