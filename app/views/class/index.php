<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Quản lý lớp học - StudyHub</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<?php $isAdmin = (($_SESSION['user_role'] ?? '') === 'admin'); ?>
<div class="dashboard">
    <?php $activeMenu = 'class'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <header class="top-header">
            <h5 class="header-title"><?= $isAdmin ? 'Quản lý lớp học' : 'Lớp học phụ trách' ?></h5>
            <div class="header-right">
                <div class="user-info">
                    <div class="text-end">
                        <strong><?= htmlspecialchars($_SESSION['user_name'] ?? 'Người dùng') ?></strong>
                        <p><?= $isAdmin ? 'Quản trị hệ thống' : 'Giảng viên' ?></p>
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
                    <h2><?= $isAdmin ? 'Danh mục Lớp học' : 'Các lớp học bạn đang phụ trách' ?></h2>
                    <p><?= $isAdmin ? 'Quản lý sĩ số tự động đồng bộ qua Trigger khi thêm, chuyển hoặc xóa sinh viên.' : 'Chỉ hiển thị các lớp có phân công giảng dạy của bạn trong hệ thống.' ?></p>
                </div>
                <span class="sql-tag">Trigger: trg_students_after_*</span>
            </div>

            <?php if (!empty($flashSuccess)): ?>
                <div class="alert alert-success border-0 shadow-sm mb-3" style="border-radius:12px;"><i class="bi bi-check-circle-fill me-2"></i><?= htmlspecialchars($flashSuccess) ?></div>
            <?php endif; ?>
            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger border-0 shadow-sm mb-3" style="border-radius:12px;"><i class="bi bi-exclamation-triangle-fill me-2"></i><?= htmlspecialchars($flashError) ?></div>
            <?php endif; ?>

            <?php if ($isAdmin): ?>
            <div class="table-card">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-plus-circle-fill text-primary"></i><span>Thêm lớp học mới</span></h4>
                </div>
                <div class="p-3">
                    <form method="POST" action="?controller=class&action=store" class="row g-2 align-items-end">
                        <div class="col-md-2">
                            <label class="form-label small fw-semibold mb-1">Mã lớp</label>
                            <input type="text" name="class_code" class="form-control form-control-sm" style="border-radius:10px; height:38px;" placeholder="CNTT03" required>
                        </div>
                        <div class="col-md-4">
                            <label class="form-label small fw-semibold mb-1">Tên lớp</label>
                            <input type="text" name="class_name" class="form-control form-control-sm" style="border-radius:10px; height:38px;" placeholder="Công nghệ thông tin 03" required>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label small fw-semibold mb-1">Sĩ số tối đa</label>
                            <input type="number" name="max_students" class="form-control form-control-sm" style="border-radius:10px; height:38px;" value="40" min="1" max="200" required>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label small fw-semibold mb-1">Cố vấn học tập</label>
                            <select name="advisor_id" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="0">-- Chưa chọn --</option>
                                <?php foreach ($teachers as $t): ?>
                                    <option value="<?= (int)$t['id'] ?>"><?= htmlspecialchars($t['full_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-2">
                            <button type="submit" class="btn-purple-solid w-100" style="height:38px;"><i class="bi bi-plus-lg me-1"></i>Thêm lớp</button>
                        </div>
                    </form>
                </div>
            </div>
            <?php endif; ?>

            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-building text-primary"></i><span>Danh sách lớp học (<?= count($classes) ?>)</span></h4>
                </div>
                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th>Mã lớp</th>
                                <th>Tên lớp</th>
                                <th>Cố vấn học tập</th>
                                <th>Sĩ số hiện tại</th>
                                <?php if ($isAdmin): ?><th class="text-center">Thao tác</th><?php endif; ?>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($classes as $c):
                                $pct = ((int)$c['max_students'] > 0) ? min(100, round(((int)$c['current_students'] / (int)$c['max_students']) * 100)) : 0;
                            ?>
                                <tr>
                                    <td><span class="badge-code"><?= htmlspecialchars($c['class_code']) ?></span></td>
                                    <td class="fw-semibold"><?= htmlspecialchars($c['class_name']) ?></td>
                                    <td><?= htmlspecialchars($c['advisor_name'] ?? 'Chưa phân công') ?></td>
                                    <td>
                                        <div class="d-flex align-items-center gap-2">
                                            <span class="fw-semibold small"><?= (int)$c['current_students'] ?> / <?= (int)$c['max_students'] ?></span>
                                            <div class="mini-progress" style="min-width:90px;"><div class="mini-progress-bar" style="width:<?= $pct ?>%;"></div></div>
                                        </div>
                                    </td>
                                    <?php if ($isAdmin): ?>
                                    <td class="text-center">
                                        <form method="POST" action="?controller=class&action=delete&id=<?= (int)$c['id'] ?>" class="d-inline" onsubmit="return confirm('Xác nhận xóa lớp <?= htmlspecialchars($c['class_code']) ?>?')">
                                            <button type="submit" class="btn btn-sm btn-outline-danger" style="border-radius:8px;"><i class="bi bi-trash3"></i></button>
                                        </form>
                                    </td>
                                    <?php endif; ?>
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
