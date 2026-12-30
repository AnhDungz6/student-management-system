<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Nhật ký hệ thống - StudyHub</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<div class="dashboard">
    <?php $activeMenu = 'audit'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <?php $headerTitle = 'Nhật ký hệ thống'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2>Nhật ký hoạt động hệ thống</h2>
                    <p>Theo dõi lịch sử cập nhật điểm, chuyển lớp, chốt học kỳ và thay đổi tài khoản theo thời gian thực.</p>
                </div>
            </div>

            <!-- Bo loc nhat ky -->
            <div class="table-card mb-3">
                <div class="p-3">
                    <form method="GET" action="" class="row g-2 align-items-end">
                        <input type="hidden" name="controller" value="audit">
                        <input type="hidden" name="action" value="index">
                        <div class="col-md-5">
                            <label class="form-label small fw-semibold text-secondary mb-1">Tìm kiếm</label>
                            <input type="text" name="keyword" class="form-control form-control-sm" style="border-radius:10px; height:38px;"
                                   value="<?= htmlspecialchars($keyword ?? '') ?>" placeholder="Hành động, chi tiết hoặc người thực hiện...">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label small fw-semibold text-secondary mb-1">Phân hệ</label>
                            <select name="table" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="">-- Tất cả phân hệ --</option>
                                <option value="grades" <?= ($tableFilter ?? '') === 'grades' ? 'selected' : '' ?>>Điểm số (grades)</option>
                                <option value="students" <?= ($tableFilter ?? '') === 'students' ? 'selected' : '' ?>>Sinh viên (students)</option>
                                <option value="subjects" <?= ($tableFilter ?? '') === 'subjects' ? 'selected' : '' ?>>Môn học (subjects)</option>
                                <option value="users" <?= ($tableFilter ?? '') === 'users' ? 'selected' : '' ?>>Tài khoản (users)</option>
                                <option value="teachers" <?= ($tableFilter ?? '') === 'teachers' ? 'selected' : '' ?>>Giảng viên (teachers)</option>
                            </select>
                        </div>
                        <div class="col-md-4 d-flex gap-2">
                            <button type="submit" class="btn-purple-solid" style="height:38px;"><i class="bi bi-funnel-fill me-1"></i>Lọc</button>
                            <?php if (!empty($keyword) || !empty($tableFilter)): ?>
                                <a href="?controller=audit&action=index" class="btn btn-sm btn-outline-secondary d-inline-flex align-items-center" style="border-radius:10px; height:38px;">Đặt lại</a>
                            <?php endif; ?>
                        </div>
                    </form>
                </div>
            </div>

            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-clock-history text-primary"></i><span>Lịch sử thao tác</span></h4>
                    <span class="badge bg-light text-secondary border"><?= count($auditLogs) ?> bản ghi</span>
                </div>
                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th>Thời gian</th>
                                <th>Phân hệ</th>
                                <th>Thao tác</th>
                                <th>Giá trị cũ</th>
                                <th>Giá trị mới</th>
                                <th>Người thực hiện</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($auditLogs)): ?>
                                <?php foreach ($auditLogs as $log): ?>
                                    <tr>
                                        <td class="text-nowrap small text-muted"><?= date('d/m/Y H:i', strtotime($log['changed_at'])) ?></td>
                                        <td><code><?= htmlspecialchars($log['table_name']) ?></code></td>
                                        <td><span class="badge-code"><?= htmlspecialchars($log['action']) ?></span></td>
                                        <td class="small text-muted"><?= htmlspecialchars($log['old_value'] ?? '—') ?></td>
                                        <td class="small fw-semibold"><?= htmlspecialchars($log['new_value'] ?? '—') ?></td>
                                        <td>
                                            <span class="fw-semibold"><?= htmlspecialchars($log['actor_name']) ?></span>
                                            <small class="d-block text-muted">
                                                <?php if ($log['user_id'] !== null): ?>
                                                    <?= htmlspecialchars($log['changed_by']) ?>
                                                    · ID <?= (int)$log['user_id'] ?>
                                                    · <?= htmlspecialchars(['admin'=>'Giáo vụ khoa', 'teacher'=>'Giảng viên', 'student'=>'Sinh viên'][$log['actor_role']] ?? $log['actor_role']) ?>
                                                <?php else: ?>
                                                    <?= $log['actor_role'] === 'system' ? 'Hệ thống' : 'Không có tài khoản liên kết' ?>
                                                <?php endif; ?>
                                            </small>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="6" class="text-center text-muted py-4">Không có bản ghi nhật ký phù hợp.</td></tr>
                            <?php endif; ?>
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
