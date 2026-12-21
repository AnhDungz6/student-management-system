<?php
$currentRole = $_SESSION['user_role'] ?? 'admin';
$activeMenu  = $activeMenu ?? 'home';
$portalLabel = match ($currentRole) {
    'teacher' => 'TEACHER PORTAL',
    'student' => 'STUDENT PORTAL',
    default   => 'ADMIN WORKSPACE',
};
$homeLink = ($currentRole === 'student') ? '?controller=report&action=myGrades' : '?controller=home';
?>
<aside class="sidebar">
    <a href="<?= $homeLink ?>" class="logo">
        <div class="logo-icon"><i class="bi bi-mortarboard"></i></div>
        <div class="logo-text">
            <h4>StudyHub</h4>
            <p><?= $portalLabel ?></p>
        </div>
    </a>

    <?php if ($currentRole === 'admin'): ?>
        <p class="menu-title">QUẢN TRỊ HỆ THỐNG</p>
        <nav class="menu-links">
            <a href="?controller=home" class="menu-link <?= $activeMenu === 'home' ? 'active' : '' ?>">
                <i class="bi bi-grid"></i><span>Tổng quan</span>
            </a>
            <a href="?controller=account&action=index" class="menu-link <?= $activeMenu === 'account' ? 'active' : '' ?>">
                <i class="bi bi-person-gear"></i><span>Quản lý tài khoản</span>
            </a>
            <a href="?controller=student&action=index" class="menu-link <?= $activeMenu === 'student' ? 'active' : '' ?>">
                <i class="bi bi-people"></i><span>Quản lý sinh viên</span>
            </a>
            <a href="?controller=class&action=index" class="menu-link <?= $activeMenu === 'class' ? 'active' : '' ?>">
                <i class="bi bi-building"></i><span>Quản lý lớp học</span>
            </a>
            <a href="?controller=subject&action=index" class="menu-link <?= $activeMenu === 'subject' ? 'active' : '' ?>">
                <i class="bi bi-book"></i><span>Quản lý môn học</span>
            </a>
            <a href="?controller=report&action=index#tab-ops" class="menu-link <?= $activeMenu === 'ops' ? 'active' : '' ?>">
                <i class="bi bi-person-workspace"></i><span>Phân công &amp; Transaction</span>
            </a>
            <a href="?controller=grade&action=index" class="menu-link <?= $activeMenu === 'grade' ? 'active' : '' ?>">
                <i class="bi bi-star"></i><span>Quản lý điểm</span>
            </a>
            <a href="?controller=report&action=index#tab-stats" class="menu-link <?= $activeMenu === 'report' ? 'active' : '' ?>">
                <i class="bi bi-graph-up-arrow"></i><span>Thống kê &amp; báo cáo</span>
            </a>
            <a href="?controller=report&action=index#tab-audit" class="menu-link <?= $activeMenu === 'audit' ? 'active' : '' ?>">
                <i class="bi bi-clock-history"></i><span>Nhật ký hệ thống</span>
            </a>
            <a href="?controller=report&action=index#tab-rbac" class="menu-link <?= $activeMenu === 'rbac' ? 'active' : '' ?>">
                <i class="bi bi-shield-lock"></i><span>Kiểm thử HQTCSDL</span>
            </a>
            <a href="?controller=profile&action=index" class="menu-link <?= $activeMenu === 'profile' ? 'active' : '' ?>">
                <i class="bi bi-person-circle"></i><span>Thông tin cá nhân</span>
            </a>
        </nav>

    <?php elseif ($currentRole === 'teacher'): ?>
        <p class="menu-title">CỔNG GIẢNG VIÊN</p>
        <nav class="menu-links">
            <a href="?controller=home" class="menu-link <?= $activeMenu === 'home' ? 'active' : '' ?>">
                <i class="bi bi-grid"></i><span>Tổng quan</span>
            </a>
            <a href="?controller=class&action=index" class="menu-link <?= $activeMenu === 'class' ? 'active' : '' ?>">
                <i class="bi bi-building"></i><span>Lớp phụ trách</span>
            </a>
            <a href="?controller=subject&action=index" class="menu-link <?= $activeMenu === 'subject' ? 'active' : '' ?>">
                <i class="bi bi-book"></i><span>Môn giảng dạy</span>
            </a>
            <a href="?controller=student&action=index" class="menu-link <?= $activeMenu === 'student' ? 'active' : '' ?>">
                <i class="bi bi-people"></i><span>Danh sách sinh viên</span>
            </a>
            <a href="?controller=grade&action=index" class="menu-link <?= $activeMenu === 'grade' ? 'active' : '' ?>">
                <i class="bi bi-star"></i><span>Quản lý điểm</span>
            </a>
            <a href="?controller=report&action=index#tab-ops" class="menu-link <?= $activeMenu === 'ops' ? 'active' : '' ?>">
                <i class="bi bi-file-earmark-arrow-up"></i><span>Nhập điểm hàng loạt</span>
            </a>
            <a href="?controller=report&action=index#tab-stats" class="menu-link <?= $activeMenu === 'report' ? 'active' : '' ?>">
                <i class="bi bi-graph-up-arrow"></i><span>Thống kê học tập</span>
            </a>
            <a href="?controller=report&action=index#tab-rbac" class="menu-link <?= $activeMenu === 'rbac' ? 'active' : '' ?>">
                <i class="bi bi-shield-lock"></i><span>Kiểm thử HQTCSDL</span>
            </a>
            <a href="?controller=profile&action=index" class="menu-link <?= $activeMenu === 'profile' ? 'active' : '' ?>">
                <i class="bi bi-person-circle"></i><span>Thông tin cá nhân</span>
            </a>
        </nav>

    <?php else: ?>
        <p class="menu-title">CỔNG SINH VIÊN</p>
        <nav class="menu-links">
            <a href="?controller=report&action=myGrades" class="menu-link <?= $activeMenu === 'myGrades' ? 'active' : '' ?>">
                <i class="bi bi-grid"></i><span>Tổng quan &amp; Bảng điểm</span>
            </a>
            <a href="?controller=report&action=myGrades#my-grades" class="menu-link">
                <i class="bi bi-journal-check"></i><span>Môn học &amp; Điểm số</span>
            </a>
            <a href="?controller=report&action=myGrades#student-rbac" class="menu-link">
                <i class="bi bi-shield-lock"></i><span>Kiểm thử phân quyền</span>
            </a>
            <a href="?controller=profile&action=index" class="menu-link <?= $activeMenu === 'profile' ? 'active' : '' ?>">
                <i class="bi bi-person-circle"></i><span>Hồ sơ &amp; Đổi mật khẩu</span>
            </a>
        </nav>
    <?php endif; ?>
</aside>
