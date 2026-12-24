<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Quản lý lớp hành chính - StudyHub</title>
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
        <?php $headerTitle = $isAdmin ? 'Quản lý lớp hành chính' : 'Lớp hành chính phụ trách'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2><?= $isAdmin ? 'Danh mục Lớp hành chính' : 'Các lớp hành chính phụ trách' ?></h2>
                    <p><?= $isAdmin ? 'Quản lý hồ sơ lớp, sĩ số và cố vấn. Chuyển lớp hành chính không thay đổi danh sách học phần.' : 'Danh sách các lớp hành chính bạn được phân công giảng dạy trong học kỳ.' ?></p>
                </div>
                <?php if ($isAdmin): ?>
                    <button type="button" class="btn-purple-solid" data-bs-toggle="modal" data-bs-target="#addClassModal">
                        <i class="bi bi-plus-circle-fill me-1"></i>Thêm lớp hành chính mới
                    </button>
                <?php endif; ?>
            </div>

            <?php if (!empty($flashSuccess)): ?>
                <div class="alert alert-success alert-dismissible fade show border-0 shadow-sm mb-3" style="border-radius:12px;">
                    <i class="bi bi-check-circle-fill me-2"></i><?= htmlspecialchars($flashSuccess) ?>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>
            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger alert-dismissible fade show border-0 shadow-sm mb-3" style="border-radius:12px;">
                    <i class="bi bi-exclamation-triangle-fill me-2"></i><?= htmlspecialchars($flashError) ?>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>

            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-building text-primary"></i><span>Danh sách lớp hành chính</span></h4>
                    <span class="badge bg-light text-secondary border"><?= count($classes) ?> lớp</span>
                </div>
                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th>Mã lớp</th>
                                <th>Tên lớp</th>
                                <th>Cố vấn học tập</th>
                                <th>Sĩ số hiện tại</th>
                                <th class="text-center">Thao tác</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($classes)): ?>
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
                                        <td class="text-center">
                                            <div class="d-inline-flex gap-2">
                                                <a href="?controller=student&action=index&class_id=<?= (int)$c['id'] ?>" class="btn btn-sm btn-outline-primary" style="border-radius:8px; font-size:12.5px;">
                                                    <i class="bi bi-people me-1"></i>Xem sinh viên
                                                </a>
                                                <?php if ($isAdmin): ?>
                                                <form method="POST" action="?controller=class&action=delete&id=<?= (int)$c['id'] ?>" class="d-inline" onsubmit="return confirm('Xác nhận xóa lớp <?= htmlspecialchars($c['class_code']) ?>?')">
                                                    <button type="submit" class="btn btn-sm btn-outline-danger" style="border-radius:8px;" title="Xóa lớp">
                                                        <i class="bi bi-trash3"></i>
                                                    </button>
                                                </form>
                                                <?php endif; ?>
                                            </div>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="5" class="text-center text-muted py-4">Chưa có lớp hành chính nào.</td></tr>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </main>
    </div>
</div>

<?php if ($isAdmin): ?>
<div class="modal fade" id="addClassModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow" style="border-radius:16px;">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-building-add text-primary me-2"></i>Thêm lớp hành chính mới</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST" action="?controller=class&action=store">
                <div class="modal-body">
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Mã lớp <span class="text-danger">*</span></label>
                        <input type="text" name="class_code" class="form-control" style="border-radius:10px;" placeholder="CNTT03" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Tên lớp <span class="text-danger">*</span></label>
                        <input type="text" name="class_name" class="form-control" style="border-radius:10px;" placeholder="Công nghệ thông tin 03" required>
                    </div>
                    <div class="row g-2">
                        <div class="col-6">
                            <label class="form-label small fw-semibold">Sĩ số tối đa</label>
                            <input type="number" name="max_students" class="form-control" style="border-radius:10px;" value="40" min="1" max="200" required>
                        </div>
                        <div class="col-6">
                            <label class="form-label small fw-semibold">Cố vấn học tập</label>
                            <select name="advisor_id" class="form-select" style="border-radius:10px;">
                                <option value="0">-- Chưa chọn --</option>
                                <?php foreach ($teachers as $t): ?>
                                    <option value="<?= (int)$t['id'] ?>"><?= htmlspecialchars($t['full_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                    </div>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-light" style="border-radius:10px;" data-bs-dismiss="modal">Hủy</button>
                    <button type="submit" class="btn-purple-solid">Lưu lớp hành chính</button>
                </div>
            </form>
        </div>
    </div>
</div>
<?php endif; ?>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
