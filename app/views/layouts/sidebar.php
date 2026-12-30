<?php
$currentRole = $_SESSION['user_role'] ?? 'admin';
$activeMenu  = $activeMenu ?? 'home';
$portalLabel = match ($currentRole) {
    'teacher' => 'GIẢNG VIÊN',
    'student' => 'SINH VIÊN',
    default   => 'GIÁO VỤ KHOA',
};
?>
<aside class="sidebar">
    <a href="?controller=home" class="logo">
        <div class="logo-icon"><i class="bi bi-mortarboard"></i></div>
        <div class="logo-text">
            <h4>StudyHub</h4>
            <p><?= $portalLabel ?></p>
        </div>
    </a>

    <?php if ($currentRole === 'admin'): ?>
        <nav class="menu-links mb-2">
            <a href="?controller=home" class="menu-link <?= $activeMenu === 'home' ? 'active' : '' ?>">
                <i class="bi bi-grid"></i><span>Tổng quan</span>
            </a>
        </nav>

        <p class="menu-title">QUẢN LÝ HỌC VỤ</p>
        <nav class="menu-links mb-2">
            <a href="?controller=account&action=index" class="menu-link <?= $activeMenu === 'account' ? 'active' : '' ?>">
                <i class="bi bi-person-gear"></i><span>Quản lý tài khoản</span>
            </a>
        </nav>

        <p class="menu-title">QUẢN LÝ ĐÀO TẠO</p>
        <nav class="menu-links mb-2">
            <a href="?controller=student&action=index" class="menu-link <?= $activeMenu === 'student' ? 'active' : '' ?>">
                <i class="bi bi-people"></i><span>Quản lý sinh viên</span>
            </a>
            <a href="?controller=class&action=index" class="menu-link <?= $activeMenu === 'class' ? 'active' : '' ?>">
                <i class="bi bi-building"></i><span>Lớp hành chính</span>
            </a>
            <a href="?controller=subject&action=index" class="menu-link <?= $activeMenu === 'subject' ? 'active' : '' ?>">
                <i class="bi bi-book"></i><span>Quản lý môn học</span>
            </a>
            <a href="?controller=assignment&action=index" class="menu-link <?= $activeMenu === 'assignment' ? 'active' : '' ?>">
                <i class="bi bi-person-workspace"></i><span>Lớp học phần</span>
            </a>
            <a href="?controller=grade&action=index" class="menu-link <?= $activeMenu === 'grade' ? 'active' : '' ?>">
                <i class="bi bi-star"></i><span>Quản lý điểm</span>
            </a>
        </nav>

        <p class="menu-title">BÁO CÁO</p>
        <nav class="menu-links mb-2">
            <a href="?controller=report&action=index" class="menu-link <?= $activeMenu === 'report' ? 'active' : '' ?>">
                <i class="bi bi-graph-up-arrow"></i><span>Thống kê &amp; Báo cáo</span>
            </a>
            <a href="?controller=audit&action=index" class="menu-link <?= $activeMenu === 'audit' ? 'active' : '' ?>">
                <i class="bi bi-clock-history"></i><span>Nhật ký hệ thống</span>
            </a>
        </nav>

        <p class="menu-title">CÁ NHÂN</p>
        <nav class="menu-links">
            <a href="?controller=profile&action=index" class="menu-link <?= $activeMenu === 'profile' ? 'active' : '' ?>">
                <i class="bi bi-person-circle"></i><span>Thông tin cá nhân</span>
            </a>
        </nav>

    <?php elseif ($currentRole === 'teacher'): ?>
        <nav class="menu-links mb-2">
            <a href="?controller=home" class="menu-link <?= $activeMenu === 'home' ? 'active' : '' ?>">
                <i class="bi bi-grid"></i><span>Tổng quan</span>
            </a>
        </nav>

        <p class="menu-title">GIẢNG DẠY</p>
        <nav class="menu-links mb-2">
            <a href="?controller=assignment&action=index" class="menu-link <?= $activeMenu === 'assignment' ? 'active' : '' ?>">
                <i class="bi bi-building"></i><span>Lớp học phần</span>
            </a>
            <a href="?controller=subject&action=index" class="menu-link <?= $activeMenu === 'subject' ? 'active' : '' ?>">
                <i class="bi bi-book"></i><span>Môn giảng dạy</span>
            </a>
            <a href="?controller=student&action=index" class="menu-link <?= $activeMenu === 'student' ? 'active' : '' ?>">
                <i class="bi bi-people"></i><span>Danh sách sinh viên</span>
            </a>
        </nav>

        <p class="menu-title">KẾT QUẢ HỌC TẬP</p>
        <nav class="menu-links mb-2">
            <a href="?controller=grade&action=index" class="menu-link <?= $activeMenu === 'grade' ? 'active' : '' ?>">
                <i class="bi bi-star"></i><span>Quản lý điểm</span>
            </a>
            <a href="?controller=report&action=index" class="menu-link <?= $activeMenu === 'report' ? 'active' : '' ?>">
                <i class="bi bi-graph-up-arrow"></i><span>Thống kê học tập</span>
            </a>
        </nav>

        <p class="menu-title">CÁ NHÂN</p>
        <nav class="menu-links">
            <a href="?controller=profile&action=index" class="menu-link <?= $activeMenu === 'profile' ? 'active' : '' ?>">
                <i class="bi bi-person-circle"></i><span>Thông tin cá nhân</span>
            </a>
        </nav>

    <?php else: ?>
        <p class="menu-title">CỔNG SINH VIÊN</p>
        <nav class="menu-links">
            <a href="?controller=home" class="menu-link <?= $activeMenu === 'home' ? 'active' : '' ?>">
                <i class="bi bi-grid"></i><span>Tổng quan học tập</span>
            </a>
            <a href="?controller=assignment&amp;action=registration" class="menu-link <?= $activeMenu === 'registration' ? 'active' : '' ?>">
                <i class="bi bi-journal-plus"></i><span>Đăng ký học phần</span>
            </a>
            <a href="?controller=assignment" class="menu-link <?= $activeMenu === 'assignment' ? 'active' : '' ?>">
                <i class="bi bi-journals"></i><span>Lớp học phần</span>
            </a>
            <a href="?controller=report&action=myGrades" class="menu-link <?= $activeMenu === 'myGrades' ? 'active' : '' ?>">
                <i class="bi bi-journal-check"></i><span>Bảng điểm cá nhân</span>
            </a>
            <a href="?controller=profile&action=index" class="menu-link <?= $activeMenu === 'profile' ? 'active' : '' ?>">
                <i class="bi bi-person-circle"></i><span>Hồ sơ cá nhân</span>
            </a>
        </nav>
    <?php endif; ?>
</aside>
