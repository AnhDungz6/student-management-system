<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Quản lý Sinh viên - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/student.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<?php $isAdmin = (($_SESSION['user_role'] ?? '') === 'admin'); ?>
<div class="dashboard">
    <?php $activeMenu = 'student'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <?php $headerTitle = $isAdmin ? 'Quản lý sinh viên' : 'Danh sách sinh viên'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <!-- Banner -->
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2><?= $isAdmin ? 'Danh mục Sinh viên' : 'Sinh viên các lớp phụ trách' ?></h2>
                    <p><?= $isAdmin ? 'Quản lý hồ sơ, lớp hành chính, tiếp nhận sinh viên mới và chuyển lớp đào tạo.' : 'Danh sách sinh viên thuộc các lớp bạn được phân công giảng dạy.' ?></p>
                </div>

                <?php if ($isAdmin): ?>
                <div class="d-flex flex-wrap gap-2">
                    <button type="button" class="btn btn-sm btn-outline-primary fw-semibold px-3" style="border-radius:10px;" data-bs-toggle="modal" data-bs-target="#transferClassModal">
                        <i class="bi bi-arrow-left-right me-1"></i>Chuyển lớp
                    </button>
                    <button type="button" class="btn btn-sm btn-outline-success fw-semibold px-3" style="border-radius:10px;" data-bs-toggle="modal" data-bs-target="#registerStudentModal">
                        <i class="bi bi-person-badge me-1"></i>Tiếp nhận SV &amp; Cấp TK
                    </button>
                    <a href="?controller=addStudent" class="btn-purple-solid text-decoration-none">
                        <i class="bi bi-plus-circle-fill me-1"></i>Thêm sinh viên
                    </a>
                </div>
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

            <!-- Thanh tim kiem & loc theo lop -->
            <div class="table-card mb-3">
                <div class="p-3">
                    <form method="GET" action="" class="row g-2 align-items-end">
                        <input type="hidden" name="controller" value="student">
                        <input type="hidden" name="action" value="index">
                        <div class="col-md-5">
                            <label class="form-label small fw-semibold text-secondary mb-1">Tìm kiếm sinh viên</label>
                            <input type="text" name="keyword" class="form-control form-control-sm" style="border-radius:10px; height:38px;"
                                   value="<?= htmlspecialchars($keyword ?? '') ?>" placeholder="Nhập mã SV, họ tên hoặc email...">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label small fw-semibold text-secondary mb-1"><?= $isAdmin ? 'Lớp hành chính' : 'Lớp học phần' ?></label>
                            <select name="class_id" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="0">-- Tất cả các lớp --</option>
                                <?php foreach ($classes as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>" <?= ((int)($classId ?? 0) === (int)$c['id']) ? 'selected' : '' ?>>
                                        <?= htmlspecialchars($c['class_code'] . ' — ' . $c['class_name']) ?>
                                    </option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-4 d-flex gap-2">
                            <button type="submit" class="btn-purple-solid" style="height:38px;"><i class="bi bi-search me-1"></i>Tìm kiếm</button>
                            <?php if (!empty($keyword) || !empty($classId)): ?>
                                <a href="?controller=student&action=index" class="btn btn-sm btn-outline-secondary d-inline-flex align-items-center" style="border-radius:10px; height:38px;">Đặt lại</a>
                            <?php endif; ?>
                        </div>
                    </form>
                </div>
            </div>

            <!-- Bang danh sach sinh vien -->
            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title">
                        <i class="bi bi-people-fill text-primary"></i>
                        <span>Danh sách sinh viên</span>
                    </h4>
                    <span class="badge bg-light text-secondary border"><?= count($students) ?> sinh viên</span>
                </div>

                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th class="text-center">ID</th>
                                <th>Mã sinh viên</th>
                                <th>Họ và tên</th>
                                <th>Email</th>
                                <th>Số điện thoại</th>
                                <th>Lớp hành chính</th>
                                <th>Ngày sinh</th>
                                <th>Giới tính</th>
                                <?php if ($isAdmin): ?><th class="text-center">Thao tác</th><?php endif; ?>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($students)): ?>
                                <?php foreach ($students as $student):
                                    $dobRaw = $student->getDateOfBirth();
                                    $dobFmt = !empty($dobRaw) ? date('d/m/Y', strtotime($dobRaw)) : '—';
                                ?>
                                    <tr>
                                        <td class="text-center text-muted fw-semibold">#<?= (int)$student->getId() ?></td>
                                        <td><span class="badge-code"><?= htmlspecialchars($student->getStudentCode()) ?></span></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($student->getFullName()) ?></td>
                                        <td><?= htmlspecialchars($student->getEmail() ?? '—') ?></td>
                                        <td><?= htmlspecialchars($student->getPhone() ?? '—') ?></td>
                                        <td><span class="badge bg-primary-subtle text-primary"><?= htmlspecialchars($student->getClassName() ?? '—') ?></span></td>
                                        <td><?= htmlspecialchars($dobFmt) ?></td>
                                        <td><?= htmlspecialchars($student->getGender() ?? '—') ?></td>
                                        <?php if ($isAdmin): ?>
                                        <td class="text-center">
                                            <div class="d-inline-flex gap-2">
                                                <a href="?controller=editStudent&id=<?= urlencode((string)$student->getId()) ?>" class="btn-action-edit" title="Chỉnh sửa sinh viên">
                                                    <i class="bi bi-pencil-square"></i>
                                                </a>
                                                <a href="?controller=deleteStudent&id=<?= urlencode((string)$student->getId()) ?>" class="btn-action-delete" title="Xóa sinh viên">
                                                    <i class="bi bi-trash3"></i>
                                                </a>
                                            </div>
                                        </td>
                                        <?php endif; ?>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="<?= $isAdmin ? 9 : 8 ?>" class="text-center text-muted py-4">Không tìm thấy sinh viên nào phù hợp.</td></tr>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </main>
    </div>
</div>

<?php if ($isAdmin): ?>
<!-- MODAL CHUYEN LOP -->
<div class="modal fade" id="transferClassModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow" style="border-radius:16px;">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-arrow-left-right text-primary me-2"></i>Chuyển lớp hành chính</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST" action="?controller=student&action=transferClass">
                <div class="modal-body">
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Chọn sinh viên</label>
                        <select name="student_id" class="form-select" style="border-radius:10px;" required>
                            <?php foreach ($students as $sv): ?>
                                <option value="<?= (int)$sv->getId() ?>"><?= htmlspecialchars($sv->getStudentCode() . ' — ' . $sv->getFullName()) ?> (Hiện tại: <?= htmlspecialchars($sv->getClassName() ?? 'Chưa xếp') ?>)</option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="mb-2">
                        <label class="form-label small fw-semibold">Chuyển sang lớp mới</label>
                        <select name="new_class_id" class="form-select" style="border-radius:10px;" required>
                            <?php foreach ($classes as $c): ?>
                                <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code'] . ' — ' . $c['class_name']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)</option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-light" style="border-radius:10px;" data-bs-dismiss="modal">Hủy</button>
                    <button type="submit" class="btn-purple-solid">Xác nhận chuyển lớp</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- MODAL TIEP NHAN SV & CAP TAI KHOAN -->
<div class="modal fade" id="registerStudentModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow" style="border-radius:16px;">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-person-plus-fill text-success me-2"></i>Tiếp nhận sinh viên mới &amp; Cấp tài khoản</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST" action="?controller=student&action=registerWithAccount">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-4">
                            <label class="form-label small fw-semibold">Mã sinh viên <span class="text-danger">*</span></label>
                            <input type="text" name="student_code" class="form-control" style="border-radius:10px;" placeholder="SV006" required>
                        </div>
                        <div class="col-md-8">
                            <label class="form-label small fw-semibold">Họ và tên <span class="text-danger">*</span></label>
                            <input type="text" name="full_name" class="form-control" style="border-radius:10px;" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Email đăng nhập <span class="text-danger">*</span></label>
                            <input type="email" name="email" class="form-control" style="border-radius:10px;" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Mật khẩu khởi tạo <span class="text-danger">*</span></label>
                            <input type="password" name="password" class="form-control" style="border-radius:10px;" value="student123" minlength="6" required>
                        </div>
                        <div class="col-md-5">
                            <label class="form-label small fw-semibold">Xếp vào lớp</label>
                            <select name="class_id" class="form-select" style="border-radius:10px;" required>
                                <?php foreach ($classes as $c): ?>
                                    <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code'] . ' — ' . $c['class_name']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)</option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-3">
                            <label class="form-label small fw-semibold">Số điện thoại</label>
                            <input type="text" name="phone" class="form-control" style="border-radius:10px;">
                        </div>
                        <div class="col-md-2">
                            <label class="form-label small fw-semibold">Ngày sinh</label>
                            <input type="date" name="date_of_birth" class="form-control" style="border-radius:10px;">
                        </div>
                        <div class="col-md-2">
                            <label class="form-label small fw-semibold">Giới tính</label>
                            <select name="gender" class="form-select" style="border-radius:10px;">
                                <option value="Nam">Nam</option>
                                <option value="Nữ">Nữ</option>
                            </select>
                        </div>
                    </div>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-light" style="border-radius:10px;" data-bs-dismiss="modal">Hủy</button>
                    <button type="submit" class="btn-purple-solid">Tạo hồ sơ &amp; tài khoản</button>
                </div>
            </form>
        </div>
    </div>
</div>
<?php endif; ?>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
