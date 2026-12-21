<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Quản lý Môn học - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/subject.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<?php $isAdmin = (($_SESSION['user_role'] ?? '') === 'admin'); ?>
<div class="dashboard">
    <?php $activeMenu = 'subject'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <?php $headerTitle = $isAdmin ? 'Quản lý môn học' : 'Môn giảng dạy'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2><?= $isAdmin ? 'Danh mục Môn học' : 'Môn học bạn giảng dạy' ?></h2>
                    <p><?= $isAdmin ? 'Quản lý danh sách các môn học, số tín chỉ và chương trình đào tạo của nhà trường.' : 'Danh sách các môn học bạn được phân công phụ trách trong học kỳ.' ?></p>
                </div>
                <?php if ($isAdmin): ?>
                    <a href="?controller=addSubject" class="btn-purple-solid text-decoration-none">
                        <i class="bi bi-plus-circle-fill me-1"></i>Thêm môn học mới
                    </a>
                <?php endif; ?>
            </div>

            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger border-0 shadow-sm mb-3" style="border-radius:12px;">
                    <i class="bi bi-exclamation-triangle-fill me-2"></i><?= htmlspecialchars($flashError) ?>
                </div>
            <?php endif; ?>

            <!-- Thanh tim kiem mon hoc -->
            <div class="table-card mb-3">
                <div class="p-3">
                    <form method="GET" action="" class="row g-2 align-items-end">
                        <input type="hidden" name="controller" value="subject">
                        <input type="hidden" name="action" value="index">
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold text-secondary mb-1">Tìm kiếm môn học</label>
                            <input type="text" name="keyword" class="form-control form-control-sm" style="border-radius:10px; height:38px;"
                                   value="<?= htmlspecialchars($keyword ?? '') ?>" placeholder="Nhập mã môn hoặc tên môn học...">
                        </div>
                        <div class="col-md-6 d-flex gap-2">
                            <button type="submit" class="btn-purple-solid" style="height:38px;"><i class="bi bi-search me-1"></i>Tìm kiếm</button>
                            <?php if (!empty($keyword)): ?>
                                <a href="?controller=subject&action=index" class="btn btn-sm btn-outline-secondary d-inline-flex align-items-center" style="border-radius:10px; height:38px;">Đặt lại</a>
                            <?php endif; ?>
                        </div>
                    </form>
                </div>
            </div>

            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title">
                        <i class="bi bi-journal-text text-primary"></i>
                        <span>Danh sách môn học</span>
                    </h4>
                    <span class="badge bg-light text-secondary border"><?= count($subjects) ?> môn</span>
                </div>

                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th class="text-center" style="width:70px;">ID</th>
                                <th style="width:160px;">Mã môn học</th>
                                <th>Tên môn học</th>
                                <th class="text-center" style="width:150px;">Số tín chỉ</th>
                                <?php if ($isAdmin): ?><th class="text-center" style="width:120px;">Thao tác</th><?php endif; ?>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($subjects)): ?>
                                <?php foreach ($subjects as $subject): ?>
                                    <tr>
                                        <td class="text-center text-muted fw-semibold">#<?= (int)$subject->getId() ?></td>
                                        <td><span class="badge-code"><?= htmlspecialchars($subject->getCode()) ?></span></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($subject->getName()) ?></td>
                                        <td class="text-center">
                                            <span class="badge-credits"><i class="bi bi-award me-1"></i><?= (int)$subject->getCredits() ?> Tín chỉ</span>
                                        </td>
                                        <?php if ($isAdmin): ?>
                                        <td class="text-center">
                                            <div class="d-inline-flex gap-2">
                                                <a href="?controller=editSubject&id=<?= (int)$subject->getId() ?>" class="btn-action-edit" title="Chỉnh sửa môn học">
                                                    <i class="bi bi-pencil-square"></i>
                                                </a>
                                                <a href="?controller=deleteSubject&id=<?= (int)$subject->getId() ?>" class="btn-action-delete" title="Xóa môn học">
                                                    <i class="bi bi-trash3"></i>
                                                </a>
                                            </div>
                                        </td>
                                        <?php endif; ?>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="<?= $isAdmin ? 5 : 4 ?>" class="text-center text-muted py-4">Không tìm thấy môn học nào.</td></tr>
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
