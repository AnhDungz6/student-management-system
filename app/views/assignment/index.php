<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Phân công giảng dạy - StudyHub</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<div class="dashboard">
    <?php $activeMenu = 'assignment'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <?php $headerTitle = 'Phân công giảng dạy'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2>Phân công giảng dạy</h2>
                    <p>Phân bổ giảng viên phụ trách từng môn học và lớp học theo học kỳ.</p>
                </div>
                <button type="button" class="btn-purple-solid" data-bs-toggle="modal" data-bs-target="#assignModal">
                    <i class="bi bi-plus-circle-fill me-1"></i>Thêm phân công
                </button>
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
                    <h4 class="table-card-title"><i class="bi bi-calendar2-week-fill text-primary"></i><span>Danh sách phân công hiện tại</span></h4>
                    <span class="badge bg-light text-secondary border"><?= count($assignments) ?> phân công</span>
                </div>
                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th>Học kỳ</th>
                                <th>Giảng viên</th>
                                <th>Môn học</th>
                                <th>Lớp phụ trách</th>
                                <th class="text-center">Sĩ số</th>
                                <th class="text-center">Thao tác</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($assignments)): ?>
                                <?php foreach ($assignments as $as): ?>
                                    <tr>
                                        <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($as['semester']) ?></span></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($as['teacher_code'] . ' — ' . $as['teacher_name']) ?></td>
                                        <td><span class="badge-code me-1"><?= htmlspecialchars($as['subject_code']) ?></span> <?= htmlspecialchars($as['subject_name']) ?></td>
                                        <td><?= htmlspecialchars($as['class_code'] . ' — ' . $as['class_name']) ?></td>
                                        <td class="text-center"><?= (int)$as['current_students'] ?> SV</td>
                                        <td class="text-center">
                                            <form method="POST" action="?controller=assignment&action=delete&id=<?= (int)$as['id'] ?>" class="d-inline" onsubmit="return confirm('Xác nhận hủy phân công này?')">
                                                <button type="submit" class="btn btn-sm btn-outline-danger" style="border-radius:8px;" title="Hủy phân công">
                                                    <i class="bi bi-trash3"></i>
                                                </button>
                                            </form>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="6" class="text-center text-muted py-4">Chưa có phân công giảng dạy nào.</td></tr>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </main>
    </div>
</div>

<!-- MODAL PHAN CONG -->
<div class="modal fade" id="assignModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow" style="border-radius:16px;">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-person-workspace text-primary me-2"></i>Phân công giảng dạy mới</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST" action="?controller=assignment&action=store">
                <div class="modal-body">
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Giảng viên</label>
                        <select name="teacher_id" class="form-select" style="border-radius:10px;" required>
                            <?php foreach ($teachers as $t): ?>
                                <option value="<?= (int)$t['id'] ?>"><?= htmlspecialchars($t['teacher_code'] . ' — ' . $t['full_name']) ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Môn học</label>
                        <select name="subject_id" class="form-select" style="border-radius:10px;" required>
                            <?php foreach ($subjects as $sub): ?>
                                <option value="<?= (int)$sub->getId() ?>"><?= htmlspecialchars($sub->getCode() . ' — ' . $sub->getName()) ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="row g-2">
                        <div class="col-7">
                            <label class="form-label small fw-semibold">Lớp học</label>
                            <select name="class_id" class="form-select" style="border-radius:10px;" required>
                                <?php foreach ($classes as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code'] . ' — ' . $c['class_name']) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-5">
                            <label class="form-label small fw-semibold">Học kỳ</label>
                            <select name="semester" class="form-select" required>
                                <?php include APP_ROOT . '/app/views/grade/semester_options.php'; ?>
                            </select>
                        </div>
                    </div>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-light" style="border-radius:10px;" data-bs-dismiss="modal">Hủy</button>
                    <button type="submit" class="btn-purple-solid">Lưu phân công</button>
                </div>
            </form>
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
