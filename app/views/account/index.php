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
        <?php $headerTitle = 'Quản lý tài khoản'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2>Quản lý tài khoản hệ thống</h2>
                    <p>Quản lý tài khoản Quản trị viên, Giảng viên và Sinh viên đồng bộ hồ sơ đào tạo.</p>
                </div>
                <button type="button" class="btn-purple-solid" data-bs-toggle="modal" data-bs-target="#createAccountModal">
                    <i class="bi bi-person-plus-fill me-1"></i>Tạo tài khoản mới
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

            <!-- Thanh tim kiem & loc vai tro -->
            <div class="table-card mb-3">
                <div class="p-3">
                    <form method="GET" action="" class="row g-2 align-items-end">
                        <input type="hidden" name="controller" value="account">
                        <input type="hidden" name="action" value="index">
                        <div class="col-md-5">
                            <label class="form-label small fw-semibold text-secondary mb-1">Tìm kiếm</label>
                            <input type="text" name="keyword" class="form-control form-control-sm" style="border-radius:10px; height:38px;"
                                   value="<?= htmlspecialchars($keyword ?? '') ?>" placeholder="Nhập họ tên, email hoặc mã hồ sơ...">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label small fw-semibold text-secondary mb-1">Vai trò</label>
                            <select name="role" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="">-- Tất cả vai trò --</option>
                                <option value="admin" <?= ($roleFilter ?? '') === 'admin' ? 'selected' : '' ?>>Quản trị viên</option>
                                <option value="teacher" <?= ($roleFilter ?? '') === 'teacher' ? 'selected' : '' ?>>Giảng viên</option>
                                <option value="student" <?= ($roleFilter ?? '') === 'student' ? 'selected' : '' ?>>Sinh viên</option>
                            </select>
                        </div>
                        <div class="col-md-4 d-flex gap-2">
                            <button type="submit" class="btn-purple-solid" style="height:38px;"><i class="bi bi-search me-1"></i>Lọc</button>
                            <?php if (!empty($keyword) || !empty($roleFilter)): ?>
                                <a href="?controller=account&action=index" class="btn btn-sm btn-outline-secondary d-inline-flex align-items-center" style="border-radius:10px; height:38px;">Đặt lại</a>
                            <?php endif; ?>
                        </div>
                    </form>
                </div>
            </div>

            <!-- Danh sach tai khoan -->
            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-people-fill text-primary"></i><span>Danh sách tài khoản</span></h4>
                    <span class="badge bg-light text-secondary border"><?= count($users) ?> tài khoản</span>
                </div>
                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th class="text-center">ID</th>
                                <th>Họ và tên</th>
                                <th>Email</th>
                                <th>Mã hồ sơ</th>
                                <th class="text-center">Vai trò</th>
                                <th>Ngày tạo</th>
                                <th class="text-center">Thao tác</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($users)): ?>
                                <?php foreach ($users as $u):
                                    $roleBadge = match ($u['role']) {
                                        'admin'   => ['bg' => 'rank-y', 'label' => 'Admin'],
                                        'teacher' => ['bg' => 'rank-k', 'label' => 'Giảng viên'],
                                        default   => ['bg' => 'rank-xs', 'label' => 'Sinh viên'],
                                    };
                                    $profileCode = $u['teacher_code'] ?? $u['student_code'] ?? '—';
                                ?>
                                    <tr>
                                        <td class="text-center text-muted fw-semibold">#<?= (int)$u['id'] ?></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($u['fullname']) ?></td>
                                        <td><?= htmlspecialchars($u['email']) ?></td>
                                        <td><span class="badge-code"><?= htmlspecialchars($profileCode) ?></span></td>
                                        <td class="text-center"><span class="badge-rank <?= $roleBadge['bg'] ?>"><?= $roleBadge['label'] ?></span></td>
                                        <td class="small text-muted"><?= date('d/m/Y H:i', strtotime($u['created_at'])) ?></td>
                                        <td class="text-center">
                                            <form method="POST" action="?controller=account&action=delete&id=<?= (int)$u['id'] ?>" class="d-inline" onsubmit="return confirm('Xác nhận xóa tài khoản <?= htmlspecialchars($u['email']) ?>?')">
                                                <button type="submit" class="btn btn-sm btn-outline-danger" style="border-radius:8px;" title="Xóa tài khoản">
                                                    <i class="bi bi-trash3"></i>
                                                </button>
                                            </form>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="7" class="text-center text-muted py-4">Không tìm thấy tài khoản phù hợp.</td></tr>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </main>
    </div>
</div>

<!-- MODAL TAO TAI KHOAN MOI -->
<div class="modal fade" id="createAccountModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow" style="border-radius:16px;">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-person-plus-fill text-primary me-2"></i>Tạo tài khoản mới</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST" action="?controller=account&action=store">
                <div class="modal-body">
                    <div class="row g-3">
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Họ và tên <span class="text-danger">*</span></label>
                            <input type="text" name="fullname" class="form-control" style="border-radius:10px;" placeholder="Nguyễn Văn A" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Email đăng nhập <span class="text-danger">*</span></label>
                            <input type="email" name="email" class="form-control" style="border-radius:10px;" placeholder="user@studyhub.edu.vn" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Mật khẩu <span class="text-danger">*</span></label>
                            <input type="password" name="password" class="form-control" style="border-radius:10px;" value="123456" minlength="6" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Vai trò</label>
                            <select name="role" id="roleSelect" class="form-select" style="border-radius:10px;">
                                <option value="student">Sinh viên</option>
                                <option value="teacher">Giảng viên</option>
                                <option value="admin">Quản trị viên</option>
                            </select>
                        </div>

                        <!-- Truong Sinh vien -->
                        <div class="col-12 row g-3 m-0 p-0" id="studentFields">
                            <div class="col-md-4">
                                <label class="form-label small fw-semibold">Mã sinh viên <span class="text-danger">*</span></label>
                                <input type="text" name="student_code" id="studentCodeInput" class="form-control" style="border-radius:10px;" placeholder="VD: SV006">
                            </div>
                            <div class="col-md-5">
                                <label class="form-label small fw-semibold">Lớp học</label>
                                <select name="class_id" class="form-select" style="border-radius:10px;">
                                    <?php foreach ($classes as $c): ?>
                                        <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code'] . ' — ' . $c['class_name']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)</option>
                                    <?php endforeach; ?>
                                </select>
                            </div>
                            <div class="col-md-3">
                                <label class="form-label small fw-semibold">Giới tính</label>
                                <select name="gender" class="form-select" style="border-radius:10px;">
                                    <option value="Nam">Nam</option>
                                    <option value="Nữ">Nữ</option>
                                </select>
                            </div>
                        </div>

                        <!-- Truong Giang vien -->
                        <div class="col-12 row g-3 m-0 p-0 d-none" id="teacherFields">
                            <div class="col-md-5">
                                <label class="form-label small fw-semibold">Mã giảng viên (trống tự tạo)</label>
                                <input type="text" name="teacher_code" class="form-control" style="border-radius:10px;" placeholder="VD: GV003">
                            </div>
                            <div class="col-md-7">
                                <label class="form-label small fw-semibold">Khoa / Bộ môn</label>
                                <input type="text" name="department" class="form-control" style="border-radius:10px;" value="Công nghệ thông tin">
                            </div>
                        </div>
                    </div>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-light" style="border-radius:10px;" data-bs-dismiss="modal">Hủy</button>
                    <button type="submit" class="btn-purple-solid"><i class="bi bi-check2-circle me-1"></i>Tạo tài khoản</button>
                </div>
            </form>
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script>
    const roleSelect       = document.getElementById('roleSelect');
    const studentFields    = document.getElementById('studentFields');
    const teacherFields    = document.getElementById('teacherFields');
    const studentCodeInput = document.getElementById('studentCodeInput');

    function toggleRoleFields() {
        const val = roleSelect.value;
        studentFields.classList.toggle('d-none', val !== 'student');
        teacherFields.classList.toggle('d-none', val !== 'teacher');
        studentCodeInput.required = (val === 'student');
    }

    roleSelect.addEventListener('change', toggleRoleFields);
    toggleRoleFields();
</script>
</body>
</html>
