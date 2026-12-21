<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Thông tin cá nhân &amp; Đổi mật khẩu - StudyHub</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<?php
    $roleLabel = match ($_SESSION['user_role'] ?? '') {
        'admin'   => 'Quản trị hệ thống',
        'teacher' => 'Giảng viên',
        default   => 'Sinh viên',
    };
?>
<div class="dashboard">
    <?php $activeMenu = 'profile'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <header class="top-header">
            <h5 class="header-title">Thông tin cá nhân &amp; Bảo mật</h5>
            <div class="header-right">
                <div class="user-info">
                    <div class="text-end">
                        <strong><?= htmlspecialchars($_SESSION['user_name'] ?? 'Người dùng') ?></strong>
                        <p><?= $roleLabel ?></p>
                    </div>
                    <div class="user-icon"><i class="bi bi-person-fill"></i></div>
                    <a href="?controller=auth&action=logout" class="header-button text-danger text-decoration-none d-flex align-items-center justify-content-center ms-2" title="Đăng xuất" onclick="return confirm('Bạn có chắc chắn muốn đăng xuất?')">
                        <i class="bi bi-box-arrow-right fs-5"></i>
                    </a>
                </div>
            </div>
        </header>

        <main class="content">
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2>Hồ sơ cá nhân &amp; Đổi mật khẩu</h2>
                    <p>Quản lý thông tin tài khoản và cập nhật mật khẩu an toàn qua Stored Procedure bảo mật.</p>
                </div>
                <div class="db-pill">
                    <span class="live-dot"></span>
                    <i class="bi bi-database-lock"></i>
                    <span>DB User: <strong><?= htmlspecialchars($activeDbUser ?? 'N/A') ?></strong></span>
                </div>
            </div>

            <?php if (!empty($flashSuccess)): ?>
                <div class="alert alert-success border-0 shadow-sm mb-3" style="border-radius:12px;"><i class="bi bi-check-circle-fill me-2"></i><?= htmlspecialchars($flashSuccess) ?></div>
            <?php endif; ?>
            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger border-0 shadow-sm mb-3" style="border-radius:12px;"><i class="bi bi-exclamation-triangle-fill me-2"></i><?= htmlspecialchars($flashError) ?></div>
            <?php endif; ?>

            <div class="row g-3">
                <div class="col-lg-6">
                    <div class="op-card">
                        <div class="op-card-head">
                            <div class="d-flex align-items-center gap-2">
                                <span class="op-icon" style="background:#ede9fe; color:#6d28d9;"><i class="bi bi-person-badge-fill"></i></span>
                                <h5 class="op-title">Thông tin tài khoản</h5>
                            </div>
                        </div>
                        <table class="table table-sm mb-0 mt-2">
                            <tr><td class="text-muted">Họ và tên</td><td class="fw-semibold"><?= htmlspecialchars($_SESSION['user_name'] ?? '') ?></td></tr>
                            <tr><td class="text-muted">Email đăng nhập</td><td><?= htmlspecialchars($_SESSION['user_email'] ?? '') ?></td></tr>
                            <tr><td class="text-muted">Vai trò ứng dụng</td><td><span class="badge-code"><?= $roleLabel ?></span></td></tr>
                            <tr><td class="text-muted">Tài khoản MariaDB</td><td><code><?= htmlspecialchars($activeDbUser ?? 'N/A') ?></code></td></tr>
                            <?php if (!empty($studentProfile)): ?>
                                <tr><td class="text-muted">Mã sinh viên</td><td><span class="badge-code"><?= htmlspecialchars($studentProfile['student_code']) ?></span></td></tr>
                                <tr><td class="text-muted">Lớp hành chính</td><td class="fw-semibold"><?= htmlspecialchars($studentProfile['class_code'] ?? '') ?></td></tr>
                                <tr><td class="text-muted">GPA tích lũy</td><td class="fw-bold" style="color:#6d28d9;"><?= htmlspecialchars((string)$studentProfile['gpa']) ?> / 10</td></tr>
                            <?php endif; ?>
                        </table>
                    </div>
                </div>

                <div class="col-lg-6" id="change-password">
                    <div class="op-card">
                        <div class="op-card-head">
                            <div class="d-flex align-items-center gap-2">
                                <span class="op-icon" style="background:#fef3c7; color:#d97706;"><i class="bi bi-key-fill"></i></span>
                                <h5 class="op-title">Đổi mật khẩu cá nhân</h5>
                            </div>
                            <span class="sql-tag">SP: sp_change_user_password</span>
                        </div>
                        <p class="op-desc">Mật khẩu được băm bcrypt và cập nhật qua Stored Procedure <code>SQL SECURITY DEFINER</code>, tự động ghi Audit Log.</p>
                        <form method="POST" action="?controller=profile&action=changePassword">
                            <div class="mb-2">
                                <label class="form-label small fw-semibold mb-1">Mật khẩu hiện tại</label>
                                <input type="password" name="current_password" class="form-control form-control-sm" style="border-radius:10px; height:38px;" required>
                            </div>
                            <div class="mb-2">
                                <label class="form-label small fw-semibold mb-1">Mật khẩu mới (tối thiểu 6 ký tự)</label>
                                <input type="password" name="new_password" class="form-control form-control-sm" style="border-radius:10px; height:38px;" minlength="6" required>
                            </div>
                            <div class="mb-3">
                                <label class="form-label small fw-semibold mb-1">Xác nhận mật khẩu mới</label>
                                <input type="password" name="confirm_password" class="form-control form-control-sm" style="border-radius:10px; height:38px;" minlength="6" required>
                            </div>
                            <button type="submit" class="btn-purple-solid"><i class="bi bi-shield-check me-1"></i>Cập nhật mật khẩu</button>
                        </form>
                    </div>
                </div>
            </div>
        </main>
    </div>
</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
