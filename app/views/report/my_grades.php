<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Bảng điểm cá nhân - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
</head>

<body>
<div class="dashboard">
    <aside class="sidebar">
        <a href="?controller=report&action=myGrades" class="logo">
            <div class="logo-icon"><i class="bi bi-mortarboard"></i></div>
            <div class="logo-text">
                <h4>StudyHub</h4>
                <p>STUDENT PORTAL</p>
            </div>
        </a>
        <p class="menu-title">CỔNG SINH VIÊN</p>
        <nav class="menu-links">
            <a href="?controller=report&action=myGrades" class="menu-link active">
                <i class="bi bi-journal-check"></i><span>Bảng điểm cá nhân</span>
            </a>
        </nav>
    </aside>

    <div class="main-area">
        <header class="top-header">
            <div class="d-flex align-items-center gap-3">
                <h5 class="header-title mb-0">Bảng điểm cá nhân</h5>
                <span class="badge bg-info-subtle text-info-emphasis border">
                    <i class="bi bi-shield-lock me-1"></i>DB User: <?= htmlspecialchars($activeDbUser ?? 'db_student') ?>
                </span>
            </div>
            <div class="header-right">
                <div class="user-info">
                    <div class="text-end">
                        <strong><?= htmlspecialchars($_SESSION['user_name'] ?? 'Sinh viên') ?></strong>
                        <p>Sinh viên (Chỉ đọc)</p>
                    </div>
                    <div class="user-icon"><i class="bi bi-person-fill"></i></div>
                    <a href="?controller=auth&action=logout" class="header-button text-danger text-decoration-none d-flex align-items-center justify-content-center ms-2" title="Đăng xuất" onclick="return confirm('Bạn có chắc chắn muốn đăng xuất?')">
                        <i class="bi bi-box-arrow-right fs-5"></i>
                    </a>
                </div>
            </div>
        </header>

        <main class="content">
            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger"><?= htmlspecialchars($flashError) ?></div>
            <?php endif; ?>

            <?php if (!empty($studentInfo)): ?>
                <div class="row g-3 mb-4">
                    <div class="col-md-4">
                        <div class="bg-white border rounded-4 p-3">
                            <small class="text-muted">SINH VIÊN</small>
                            <h5 class="fw-bold mb-1"><?= htmlspecialchars($studentInfo['full_name']) ?></h5>
                            <span class="badge bg-primary-subtle text-primary"><?= htmlspecialchars($studentInfo['student_code']) ?></span>
                            <span class="badge bg-secondary-subtle text-dark ms-1">Lớp <?= htmlspecialchars($studentInfo['class_code'] ?? '') ?></span>
                        </div>
                    </div>
                    <div class="col-md-4">
                        <div class="bg-white border rounded-4 p-3">
                            <small class="text-muted">GPA TÍCH LŨY (fn_calc_student_gpa)</small>
                            <h3 class="fw-bold text-primary mb-0"><?= htmlspecialchars((string)$studentInfo['gpa']) ?> / 10</h3>
                        </div>
                    </div>
                    <div class="col-md-4">
                        <div class="bg-white border rounded-4 p-3">
                            <small class="text-muted">TÍN CHỈ TÍCH LŨY</small>
                            <h3 class="fw-bold text-success mb-0"><?= (int)$studentInfo['earned_credits'] ?> tín chỉ</h3>
                        </div>
                    </div>
                </div>
            <?php endif; ?>

            <div class="bg-white border rounded-4 p-4 mb-4">
                <h6 class="fw-bold mb-3"><i class="bi bi-table text-primary me-2"></i>Chi tiết điểm học tập (SP: <code>sp_get_student_transcript</code>)</h6>
                <div class="table-responsive">
                    <table class="table table-hover align-middle mb-0">
                        <thead class="table-light">
                            <tr>
                                <th>Học kỳ</th>
                                <th>Mã môn</th>
                                <th>Tên môn học</th>
                                <th class="text-center">Tín chỉ</th>
                                <th class="text-center">Điểm số</th>
                                <th class="text-center">Điểm chữ</th>
                                <th class="text-center">Kết quả</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($transcript)): ?>
                                <?php foreach ($transcript as $row): ?>
                                    <tr>
                                        <td><?= htmlspecialchars($row['semester']) ?></td>
                                        <td><code><?= htmlspecialchars($row['subject_code']) ?></code></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($row['subject_name']) ?></td>
                                        <td class="text-center"><?= (int)$row['credits'] ?></td>
                                        <td class="text-center fw-bold"><?= htmlspecialchars((string)$row['score']) ?></td>
                                        <td class="text-center"><span class="badge bg-primary-subtle text-primary"><?= htmlspecialchars($row['letter_grade']) ?></span></td>
                                        <td class="text-center">
                                            <span class="badge <?= $row['result_label'] === 'Đạt' ? 'bg-success-subtle text-success' : 'bg-danger-subtle text-danger' ?>">
                                                <?= htmlspecialchars($row['result_label']) ?>
                                            </span>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="7" class="text-center text-muted py-4">Chưa có bản ghi điểm nào.</td></tr>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>

            <!-- Demo kiem thu phan quyen RBAC tren tai khoan db_student -->
            <div class="bg-white border rounded-4 p-4">
                <h6 class="fw-bold mb-2"><i class="bi bi-shield-exclamation text-danger me-2"></i>Kiểm thử phân quyền MySQL trên tài khoản <code><?= htmlspecialchars($activeDbUser ?? 'db_student') ?></code></h6>
                <p class="small text-muted">Tài khoản sinh viên chỉ được gọi SP cá nhân <code>sp_get_student_transcript</code>, bị MySQL chặn khi đọc điểm/hồ sơ sinh viên khác (<code>v_grade_details</code>, <code>v_student_overview</code>), đọc <code>users</code>/<code>audit_logs</code> hoặc <code>DELETE</code>:</p>
                <form method="POST" action="?controller=report&action=testRbac" class="d-flex flex-wrap gap-2 mb-3">
                    <button type="submit" name="probe" value="read_all_grades" class="btn btn-sm btn-outline-danger">Thử SELECT v_grade_details (xem điểm SV khác)</button>
                    <button type="submit" name="probe" value="read_all_students" class="btn btn-sm btn-outline-danger">Thử SELECT v_student_overview (xem SV khác)</button>
                    <button type="submit" name="probe" value="read_users" class="btn btn-sm btn-outline-danger">Thử SELECT bảng users</button>
                    <button type="submit" name="probe" value="read_audit" class="btn btn-sm btn-outline-danger">Thử SELECT bảng audit_logs</button>
                    <button type="submit" name="probe" value="delete_grades" class="btn btn-sm btn-outline-danger">Thử DELETE trên grades</button>
                </form>
                <?php if (!empty($rbacResult)): ?>
                    <div class="alert <?= $rbacResult['allowed'] ? 'alert-info' : 'alert-warning' ?> mb-0 small">
                        <div><strong>SQL:</strong> <code><?= htmlspecialchars($rbacResult['sql']) ?></code></div>
                        <div class="mt-1"><strong>Kết quả:</strong> <?= htmlspecialchars($rbacResult['message']) ?></div>
                    </div>
                <?php endif; ?>
            </div>
        </main>
    </div>
</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
