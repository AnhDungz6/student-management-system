<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Quản lý tài khoản - StudyHub</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<div class="dashboard">
    <?php $activeMenu = 'account'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <header class="top-header">
            <h5 class="header-title">Quản lý tài khoản hệ thống</h5>
            <div class="header-right">
                <div class="user-info">
                    <div class="text-end">
                        <strong><?= htmlspecialchars($_SESSION['user_name'] ?? 'Admin') ?></strong>
                        <p>Quản trị hệ thống</p>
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
                    <h2>Quản lý tài khoản &amp; Phân quyền</h2>
                    <p>Cấp tài khoản đăng nhập cho Quản trị viên, Giảng viên và Sinh viên. Trigger bảo vệ không cho xóa Admin cuối cùng.</p>
                </div>
                <span class="sql-tag">Trigger: trg_users_before_delete</span>
            </div>

            <?php if (!empty($flashSuccess)): ?>
                <div class="alert alert-success border-0 shadow-sm mb-3" style="border-radius:12px;"><i class="bi bi-check-circle-fill me-2"></i><?= htmlspecialchars($flashSuccess) ?></div>
            <?php endif; ?>
            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger border-0 shadow-sm mb-3" style="border-radius:12px;"><i class="bi bi-exclamation-triangle-fill me-2"></i><?= htmlspecialchars($flashError) ?></div>
            <?php endif; ?>

            <!-- Form them tai khoan -->
            <div class="table-card">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-person-plus-fill text-primary"></i><span>Tạo tài khoản mới</span></h4>
                </div>
                <div class="p-3">
                    <form method="POST" action="?controller=account&action=store" class="row g-2 align-items-end">
                        <div class="col-md-3">
                            <label class="form-label small fw-semibold mb-1">Họ và tên</label>
                            <input type="text" name="fullname" class="form-control form-control-sm" style="border-radius:10px; height:38px;" placeholder="Nguyễn Văn A" required>
                        </div>
                        <div class="col-md-3">
                            <label class="form-label small fw-semibold mb-1">Email đăng nhập</label>
                            <input type="email" name="email" class="form-control form-control-sm" style="border-radius:10px; height:38px;" placeholder="user@studyhub.edu.vn" required>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label small fw-semibold mb-1">Mật khẩu</label>
                            <input type="password" name="password" class="form-control form-control-sm" style="border-radius:10px; height:38px;" value="123456" required>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label small fw-semibold mb-1">Vai trò</label>
                            <select name="role" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="student">Sinh viên</option>
                                <option value="teacher">Giảng viên</option>
                                <option value="admin">Quản trị viên</option>
                            </select>
                        </div>
                        <div class="col-md-2">
                            <button type="submit" class="btn-purple-solid w-100" style="height:38px;"><i class="bi bi-plus-circle me-1"></i>Tạo mới</button>
                        </div>
                    </form>
                </div>
            </div>

            <!-- Danh sach tai khoan -->
            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-people-fill text-primary"></i><span>Danh sách tài khoản (<?= count($users) ?>)</span></h4>
                </div>
                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th class="text-center">ID</th>
                                <th>Họ và tên</th>
                                <th>Email</th>
                                <th class="text-center">Vai trò</th>
                                <th>Ngày tạo</th>
                                <th class="text-center">Thao tác</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($users as $u):
                                $roleBadge = match ($u['role']) {
                                    'admin'   => ['bg' => 'rank-y', 'label' => 'Admin'],
                                    'teacher' => ['bg' => 'rank-k', 'label' => 'Giảng viên'],
                                    default   => ['bg' => 'rank-xs', 'label' => 'Sinh viên'],
                                };
                            ?>
                                <tr>
                                    <td class="text-center text-muted fw-semibold">#<?= (int)$u['id'] ?></td>
                                    <td class="fw-semibold"><?= htmlspecialchars($u['fullname']) ?></td>
                                    <td><?= htmlspecialchars($u['email']) ?></td>
                                    <td class="text-center"><span class="badge-rank <?= $roleBadge['bg'] ?>"><?= $roleBadge['label'] ?></span></td>
                                    <td class="small text-muted"><?= htmlspecialchars($u['created_at']) ?></td>
                                    <td class="text-center">
                                        <form method="POST" action="?controller=account&action=delete&id=<?= (int)$u['id'] ?>" class="d-inline" onsubmit="return confirm('Xác nhận xóa tài khoản <?= htmlspecialchars($u['email']) ?>?')">
                                            <button type="submit" class="btn btn-sm btn-outline-danger" style="border-radius:8px;" title="Xóa tài khoản">
                                                <i class="bi bi-trash3"></i>
                                            </button>
                                        </form>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </main>
    </div>
</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
