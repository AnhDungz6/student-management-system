<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Bảng điểm cá nhân - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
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
            <h5 class="header-title">Bảng điểm cá nhân</h5>
            <div class="header-right">
                <div class="user-info">
                    <div class="text-end">
                        <strong><?= htmlspecialchars($_SESSION['user_name'] ?? 'Sinh viên') ?></strong>
                        <p>Sinh viên (Chỉ xem cá nhân)</p>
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
                    <h2>Kết quả học tập cá nhân</h2>
                    <p>Dữ liệu được truy xuất bảo mật theo từng dòng (Row-Level Security) chỉ dành riêng cho tài khoản của bạn.</p>
                </div>
                <div class="db-pill">
                    <span class="live-dot"></span>
                    <i class="bi bi-database-lock"></i>
                    <span>DB User: <strong><?= htmlspecialchars($activeDbUser ?? 'db_student') ?></strong></span>
                </div>
            </div>

            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger border-0 shadow-sm mb-3" style="border-radius: 12px;"><?= htmlspecialchars($flashError) ?></div>
            <?php endif; ?>

            <?php if (!empty($studentInfo)): ?>
                <div class="kpi-grid" style="grid-template-columns: repeat(3, minmax(0, 1fr));">
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Sinh viên • <?= htmlspecialchars($studentInfo['class_code'] ?? '') ?></div>
                            <div class="kpi-value" style="font-size: 19px;"><?= htmlspecialchars($studentInfo['full_name']) ?></div>
                            <span class="badge-code mt-1"><?= htmlspecialchars($studentInfo['student_code']) ?></span>
                        </div>
                        <div class="kpi-icon purple"><i class="bi bi-person-vcard-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">GPA tích lũy</div>
                            <div class="kpi-value" style="color: #6d28d9;"><?= htmlspecialchars((string)$studentInfo['gpa']) ?> <small class="fs-6 text-muted">/ 10</small></div>
                        </div>
                        <div class="kpi-icon green"><i class="bi bi-award-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Tín chỉ tích lũy</div>
                            <div class="kpi-value"><?= (int)$studentInfo['earned_credits'] ?> <small class="fs-6 text-muted">TC</small></div>
                        </div>
                        <div class="kpi-icon blue"><i class="bi bi-journal-bookmark-fill"></i></div>
                    </div>
                </div>
            <?php endif; ?>

            <div class="table-card">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-table text-primary"></i><span>Chi tiết bảng điểm các môn</span></h4>
                    <span class="sql-tag">SP: sp_get_student_transcript</span>
                </div>
                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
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
                                        <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($row['semester']) ?></span></td>
                                        <td><span class="badge-code"><?= htmlspecialchars($row['subject_code']) ?></span></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($row['subject_name']) ?></td>
                                        <td class="text-center"><?= (int)$row['credits'] ?></td>
                                        <td class="text-center fw-bold" style="color: #6d28d9;"><?= htmlspecialchars((string)$row['score']) ?></td>
                                        <td class="text-center"><span class="badge-rank rank-g"><?= htmlspecialchars($row['letter_grade']) ?></span></td>
                                        <td class="text-center">
                                            <span class="badge-rank <?= $row['result_label'] === 'Đạt' ? 'rank-xs' : 'rank-y' ?>">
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

            <!-- Kiem thu phan quyen RBAC tren tai khoan db_student -->
            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-shield-exclamation text-danger"></i><span>Kiểm thử bảo mật RBAC trên tài khoản <code><?= htmlspecialchars($activeDbUser ?? 'db_student') ?></code></span></h4>
                    <span class="sql-tag">Row-Level Security</span>
                </div>
                <div class="p-4">
                    <p class="small text-muted mb-3">Tài khoản sinh viên bị MariaDB chặn khi đọc dữ liệu của sinh viên khác (<code>v_grade_details</code>, <code>v_student_overview</code>), đọc <code>users</code>/<code>audit_logs</code> hoặc <code>DELETE</code>:</p>
                    <form method="POST" action="?controller=report&action=testRbac" class="d-flex flex-wrap gap-2 mb-3">
                        <button type="submit" name="probe" value="read_all_grades" class="btn btn-sm btn-outline-danger" style="border-radius: 10px;">Thử SELECT v_grade_details (SV khác)</button>
                        <button type="submit" name="probe" value="read_all_students" class="btn btn-sm btn-outline-danger" style="border-radius: 10px;">Thử SELECT v_student_overview (SV khác)</button>
                        <button type="submit" name="probe" value="read_users" class="btn btn-sm btn-outline-danger" style="border-radius: 10px;">Thử SELECT bảng users</button>
                        <button type="submit" name="probe" value="read_audit" class="btn btn-sm btn-outline-danger" style="border-radius: 10px;">Thử SELECT bảng audit_logs</button>
                        <button type="submit" name="probe" value="delete_grades" class="btn btn-sm btn-outline-danger" style="border-radius: 10px;">Thử DELETE trên grades</button>
                    </form>
                    <?php if (!empty($rbacResult)): ?>
                        <div class="rbac-console">
                            <div class="sql-line">&gt; <?= htmlspecialchars($rbacResult['sql']) ?></div>
                            <div class="mt-2 <?= $rbacResult['allowed'] ? 'res-allowed' : 'res-denied' ?>">
                                <?= htmlspecialchars($rbacResult['message']) ?>
                            </div>
                        </div>
                    <?php endif; ?>
                </div>
            </div>
        </main>
    </div>
</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
