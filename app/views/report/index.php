<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Báo cáo & HQTCSDL - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <style>
        .dbms-card {
            background: #fff;
            border: 1px solid #eceef5;
            border-radius: 16px;
            padding: 20px 24px;
            box-shadow: 0 2px 10px rgba(20, 20, 60, 0.03);
            margin-bottom: 20px;
        }
        .db-badge {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            background: #f1f5f9;
            color: #334155;
            border: 1px solid #cbd5e1;
            border-radius: 999px;
            padding: 4px 12px;
            font-size: 12px;
            font-weight: 600;
        }
        .section-title {
            font-size: 16px;
            font-weight: 700;
            color: #1e293b;
            margin-bottom: 14px;
            display: flex;
            align-items: center;
            gap: 8px;
        }
        .badge-rank {
            padding: 4px 10px;
            border-radius: 999px;
            font-size: 12px;
            font-weight: 600;
        }
        .rank-xs { background: #dcfce7; color: #166534; }
        .rank-g  { background: #dbeafe; color: #1e40af; }
        .rank-k  { background: #fef9c3; color: #854d0e; }
        .rank-tb { background: #f1f5f9; color: #475569; }
        .rank-y  { background: #fee2e2; color: #991b1b; }
    </style>
</head>

<body>
<?php $isAdmin = (($_SESSION['user_role'] ?? '') === 'admin'); ?>
<div class="dashboard">
    <aside class="sidebar">
        <a href="?controller=home" class="logo">
            <div class="logo-icon"><i class="bi bi-mortarboard"></i></div>
            <div class="logo-text">
                <h4>StudyHub</h4>
                <p>ACADEMIC WORKSPACE</p>
            </div>
        </a>
        <p class="menu-title">HỆ THỐNG QUẢN LÝ</p>
        <nav class="menu-links">
            <a href="?controller=home" class="menu-link"><i class="bi bi-grid"></i><span>Trang chủ</span></a>
            <a href="?controller=student&action=index" class="menu-link"><i class="bi bi-people"></i><span>Quản lý sinh viên</span></a>
            <a href="?controller=subject&action=index" class="menu-link"><i class="bi bi-book"></i><span>Quản lý môn học</span></a>
            <a href="?controller=grade&action=index" class="menu-link"><i class="bi bi-star"></i><span>Quản lý điểm</span></a>
            <a href="?controller=report&action=index" class="menu-link active"><i class="bi bi-database-check"></i><span>Báo cáo &amp; HQTCSDL</span></a>
        </nav>
    </aside>

    <div class="main-area">
        <header class="top-header">
            <div class="d-flex align-items-center gap-3">
                <h5 class="header-title mb-0">Báo cáo, Transaction &amp; Phân quyền HQTCSDL</h5>
                <span class="db-badge" title="Tài khoản MariaDB/MySQL đang kết nối">
                    <i class="bi bi-shield-lock-fill text-primary"></i>
                    DB User: <?= htmlspecialchars($activeDbUser ?? 'N/A') ?>
                </span>
            </div>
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
            <?php if (!empty($flashSuccess)): ?>
                <div class="alert alert-success alert-dismissible fade show" role="alert">
                    <i class="bi bi-check-circle-fill me-2"></i><?= htmlspecialchars($flashSuccess) ?>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>
            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger alert-dismissible fade show" role="alert">
                    <i class="bi bi-exclamation-triangle-fill me-2"></i><?= htmlspecialchars($flashError) ?>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>

            <!-- 1. BO LOC BAO CAO LOP & GPA (sp_get_class_report + v_student_gpa_ranking) -->
            <div class="dbms-card">
                <div class="section-title"><i class="bi bi-bar-chart-line-fill text-primary"></i> 1. Báo cáo tổng hợp theo Lớp &amp; Học kỳ (SP: <code>sp_get_class_report</code>)</div>
                <form method="GET" action="" class="row g-2 align-items-end mb-3">
                    <input type="hidden" name="controller" value="report">
                    <input type="hidden" name="action" value="index">
                    <div class="col-md-4">
                        <label class="form-label small fw-semibold">Lớp học</label>
                        <select name="class_id" class="form-select form-select-sm">
                            <option value="0">-- Tất cả các lớp --</option>
                            <?php foreach ($classes as $c): ?>
                                <option value="<?= (int)$c['id'] ?>" <?= ($selectedClassId == $c['id']) ? 'selected' : '' ?>>
                                    <?= htmlspecialchars($c['class_code'] . ' - ' . $c['class_name']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)
                                </option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="col-md-3">
                        <label class="form-label small fw-semibold">Học kỳ</label>
                        <input type="text" name="semester" class="form-control form-control-sm" value="<?= htmlspecialchars($selectedSemester) ?>" placeholder="2025-1">
                    </div>
                    <div class="col-md-3">
                        <button type="submit" class="btn btn-sm btn-primary"><i class="bi bi-funnel me-1"></i>Xem báo cáo</button>
                    </div>
                </form>

                <div class="table-responsive">
                    <table class="table table-sm table-hover align-middle mb-0">
                        <thead class="table-light">
                            <tr>
                                <th>Mã lớp</th>
                                <th>Tên lớp</th>
                                <th class="text-center">Sĩ số</th>
                                <th class="text-center">Lượt điểm</th>
                                <th class="text-center">Điểm TB</th>
                                <th class="text-center">Giỏi (&ge;8)</th>
                                <th class="text-center">Đạt (&ge;4)</th>
                                <th class="text-center">Trượt (&lt;4)</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($classReports as $cr): ?>
                                <tr>
                                    <td><span class="badge bg-primary-subtle text-primary"><?= htmlspecialchars($cr['class_code']) ?></span></td>
                                    <td><?= htmlspecialchars($cr['class_name']) ?></td>
                                    <td class="text-center fw-semibold"><?= (int)$cr['current_students'] ?> / <?= (int)$cr['max_students'] ?></td>
                                    <td class="text-center"><?= (int)$cr['total_grade_entries'] ?></td>
                                    <td class="text-center fw-bold text-primary"><?= htmlspecialchars((string)$cr['avg_score']) ?></td>
                                    <td class="text-center text-success fw-semibold"><?= (int)$cr['excellent_count'] ?></td>
                                    <td class="text-center"><?= (int)$cr['passed_count'] ?></td>
                                    <td class="text-center text-danger fw-semibold"><?= (int)$cr['failed_count'] ?></td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            </div>

            <!-- 2. XEP HANG GPA & THONG KE MON HOC -->
            <div class="row">
                <div class="col-lg-7">
                    <div class="dbms-card">
                        <div class="section-title"><i class="bi bi-trophy-fill text-warning"></i> 2. Xếp hạng GPA (View: <code>v_student_gpa_ranking</code> &amp; FN: <code>fn_calc_student_gpa</code>)</div>
                        <div class="table-responsive">
                            <table class="table table-sm table-hover align-middle mb-0">
                                <thead class="table-light">
                                    <tr>
                                        <th>Mã SV</th>
                                        <th>Họ tên</th>
                                        <th>Lớp</th>
                                        <th class="text-center">Tín chỉ</th>
                                        <th class="text-center">GPA</th>
                                        <th class="text-center">Xếp loại</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <?php foreach ($gpaRanking as $r):
                                        $rankClass = match ($r['academic_rank']) {
                                            'Xuất sắc' => 'rank-xs',
                                            'Giỏi'     => 'rank-g',
                                            'Khá'      => 'rank-k',
                                            'Yếu'      => 'rank-y',
                                            default    => 'rank-tb',
                                        };
                                    ?>
                                        <tr>
                                            <td><code><?= htmlspecialchars($r['student_code']) ?></code></td>
                                            <td class="fw-semibold"><?= htmlspecialchars($r['full_name']) ?></td>
                                            <td><?= htmlspecialchars($r['class_code'] ?? '') ?></td>
                                            <td class="text-center"><?= (int)$r['earned_credits'] ?></td>
                                            <td class="text-center fw-bold"><?= htmlspecialchars((string)$r['gpa']) ?></td>
                                            <td class="text-center"><span class="badge-rank <?= $rankClass ?>"><?= htmlspecialchars($r['academic_rank']) ?></span></td>
                                        </tr>
                                    <?php endforeach; ?>
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>

                <div class="col-lg-5">
                    <div class="dbms-card">
                        <div class="section-title"><i class="bi bi-journal-bookmark-fill text-success"></i> 3. Thống kê Môn học (View: <code>v_subject_statistics</code>)</div>
                        <div class="table-responsive">
                            <table class="table table-sm table-hover align-middle mb-0">
                                <thead class="table-light">
                                    <tr>
                                        <th>Môn học</th>
                                        <th class="text-center">SL</th>
                                        <th class="text-center">TB</th>
                                        <th class="text-center">Qua môn</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <?php foreach ($subjectStats as $st): ?>
                                        <tr>
                                            <td>
                                                <div class="fw-semibold small"><?= htmlspecialchars($st['name']) ?></div>
                                                <small class="text-muted"><?= htmlspecialchars($st['code']) ?> • <?= (int)$st['credits'] ?> TC</small>
                                            </td>
                                            <td class="text-center"><?= (int)$st['student_count'] ?></td>
                                            <td class="text-center fw-semibold"><?= htmlspecialchars((string)$st['avg_score']) ?></td>
                                            <td class="text-center"><span class="badge bg-success-subtle text-success"><?= htmlspecialchars((string)$st['pass_rate']) ?>%</span></td>
                                        </tr>
                                    <?php endforeach; ?>
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>

            <!-- 3. CONG CU TRANSACTION (ACID DEMO) -->
            <div class="dbms-card" id="transactions">
                <div class="section-title"><i class="bi bi-arrow-repeat text-primary"></i> 4. Thao tác Transaction ACID (COMMIT / ROLLBACK)</div>
                <div class="row g-3">
                    <!-- Batch Import Grades (Admin & Teacher) -->
                    <div class="col-md-6">
                        <div class="border rounded-3 p-3 h-100">
                            <h6 class="fw-bold mb-1">TV3: Nhập điểm hàng loạt (<code>sp_tx_batch_import_grades</code>)</h6>
                            <p class="small text-muted mb-2">1 dòng sai mã SV hoặc điểm &gt; 10 sẽ tự động <strong>ROLLBACK</strong> toàn bộ.</p>
                            <form method="POST" action="?controller=report&action=batchImportGrades">
                                <div class="row g-2 mb-2">
                                    <div class="col-7">
                                        <select name="subject_id" class="form-select form-select-sm" required>
                                            <?php foreach ($subjects as $sub): ?>
                                                <option value="<?= (int)$sub->getId() ?>"><?= htmlspecialchars($sub->getCode() . ' - ' . $sub->getName()) ?></option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                    <div class="col-5">
                                        <input type="text" name="semester" class="form-control form-control-sm" value="2025-1" required>
                                    </div>
                                </div>
                                <input type="text" name="payload" class="form-control form-control-sm mb-2" placeholder="SV001:8.5;SV002:9.0" required>
                                <button type="submit" class="btn btn-sm btn-primary">Chạy Transaction nhập điểm</button>
                            </form>
                        </div>
                    </div>

                    <?php if ($isAdmin): ?>
                    <!-- Transfer Class (Admin only) -->
                    <div class="col-md-6">
                        <div class="border rounded-3 p-3 h-100">
                            <h6 class="fw-bold mb-1">TV1: Chuyển lớp sinh viên (<code>sp_tx_transfer_student_class</code>)</h6>
                            <p class="small text-muted mb-2">Khóa dòng <code>FOR UPDATE</code>, kiểm tra sĩ số tối đa, đổi lớp &amp; ghi Audit Log.</p>
                            <form method="POST" action="?controller=report&action=transferClass">
                                <div class="row g-2 mb-2">
                                    <div class="col-6">
                                        <select name="student_id" class="form-select form-select-sm" required>
                                            <?php foreach ($students as $sv): ?>
                                                <option value="<?= (int)$sv->getId() ?>"><?= htmlspecialchars($sv->getStudentCode() . ' - ' . $sv->getFullName()) ?> (<?= htmlspecialchars($sv->getClassName() ?? '') ?>)</option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                    <div class="col-6">
                                        <select name="new_class_id" class="form-select form-select-sm" required>
                                            <?php foreach ($classes as $c): ?>
                                                <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)</option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                </div>
                                <button type="submit" class="btn btn-sm btn-primary">Chạy Transaction chuyển lớp</button>
                            </form>
                        </div>
                    </div>

                    <!-- Lock Semester (Admin only) -->
                    <div class="col-md-6">
                        <div class="border rounded-3 p-3 h-100">
                            <h6 class="fw-bold mb-1">TV4: Chốt &amp; Khóa điểm học kỳ (<code>sp_tx_lock_semester_grades</code>)</h6>
                            <p class="small text-muted mb-2">Chuyển trạng thái sang <code>locked</code>; sau khi khóa, Trigger sẽ chặn mọi thao tác sửa điểm.</p>
                            <form method="POST" action="?controller=report&action=lockSemester" class="d-flex gap-2">
                                <input type="text" name="semester" class="form-control form-control-sm" value="2025-1" required>
                                <button type="submit" class="btn btn-sm btn-warning text-nowrap" onclick="return confirm('Xác nhận khóa toàn bộ điểm học kỳ này?')">Khóa học kỳ</button>
                            </form>
                        </div>
                    </div>

                    <!-- Assign Teacher (Admin only) -->
                    <div class="col-md-6">
                        <div class="border rounded-3 p-3 h-100">
                            <h6 class="fw-bold mb-1">TV2: Phân công giảng dạy (<code>sp_assign_teacher_subject</code>)</h6>
                            <form method="POST" action="?controller=report&action=assignTeacher" class="row g-2">
                                <div class="col-4">
                                    <select name="teacher_id" class="form-select form-select-sm">
                                        <?php foreach ($teachers as $t): ?>
                                            <option value="<?= (int)$t['id'] ?>"><?= htmlspecialchars($t['teacher_code'] . ' - ' . $t['full_name']) ?></option>
                                        <?php endforeach; ?>
                                    </select>
                                </div>
                                <div class="col-4">
                                    <select name="subject_id" class="form-select form-select-sm">
                                        <?php foreach ($subjects as $sub): ?>
                                            <option value="<?= (int)$sub->getId() ?>"><?= htmlspecialchars($sub->getCode()) ?></option>
                                        <?php endforeach; ?>
                                    </select>
                                </div>
                                <div class="col-4">
                                    <select name="class_id" class="form-select form-select-sm">
                                        <?php foreach ($classes as $c): ?>
                                            <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code']) ?></option>
                                        <?php endforeach; ?>
                                    </select>
                                </div>
                                <div class="col-12">
                                    <input type="hidden" name="semester" value="2025-1">
                                    <button type="submit" class="btn btn-sm btn-outline-primary">Phân công</button>
                                </div>
                            </form>
                        </div>
                    </div>

                    <!-- TV5: Register Student With Account (Admin only) -->
                    <div class="col-12">
                        <div class="border rounded-3 p-3">
                            <h6 class="fw-bold mb-1">TV5: Đăng ký sinh viên kèm tài khoản đăng nhập (<code>sp_tx_register_student_with_account</code>)</h6>
                            <p class="small text-muted mb-2">Tạo đồng bộ <code>users</code> + <code>students</code> + tăng sĩ số lớp + ghi <code>audit_logs</code> trong 1 Transaction; trùng email/mã SV hoặc lớp đầy sẽ <strong>ROLLBACK</strong> toàn bộ.</p>
                            <form method="POST" action="?controller=report&action=registerStudent" class="row g-2">
                                <div class="col-md-2">
                                    <input type="text" name="student_code" class="form-control form-control-sm" placeholder="Mã SV (VD: SV006)" required>
                                </div>
                                <div class="col-md-3">
                                    <input type="text" name="full_name" class="form-control form-control-sm" placeholder="Họ và tên" required>
                                </div>
                                <div class="col-md-3">
                                    <input type="email" name="email" class="form-control form-control-sm" placeholder="Email đăng nhập" required>
                                </div>
                                <div class="col-md-2">
                                    <input type="password" name="password" class="form-control form-control-sm" placeholder="Mật khẩu" value="student123" required>
                                </div>
                                <div class="col-md-2">
                                    <select name="class_id" class="form-select form-select-sm" required>
                                        <?php foreach ($classes as $c): ?>
                                            <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)</option>
                                        <?php endforeach; ?>
                                    </select>
                                </div>
                                <div class="col-md-2">
                                    <input type="text" name="phone" class="form-control form-control-sm" placeholder="Số điện thoại">
                                </div>
                                <div class="col-md-2">
                                    <input type="date" name="date_of_birth" class="form-control form-control-sm">
                                </div>
                                <div class="col-md-2">
                                    <select name="gender" class="form-select form-select-sm">
                                        <option value="Nam">Nam</option>
                                        <option value="Nữ">Nữ</option>
                                    </select>
                                </div>
                                <div class="col-md-6">
                                    <button type="submit" class="btn btn-sm btn-success"><i class="bi bi-person-plus-fill me-1"></i>Chạy Transaction tạo SV + Tài khoản</button>
                                </div>
                            </form>
                        </div>
                    </div>
                    <?php endif; ?>
                </div>
            </div>

            <!-- 4. KIEM THU PHAN QUYEN RBAC TANG MYSQL -->
            <div class="dbms-card" id="rbac">
                <div class="section-title"><i class="bi bi-shield-check text-danger"></i> 5. Kiểm thử phân quyền trực tiếp tầng MySQL/MariaDB (User hiện tại: <code><?= htmlspecialchars($activeDbUser ?? 'N/A') ?></code>)</div>
                <p class="small text-muted">Bấm thử các lệnh SQL bên dưới để chứng minh HQTCSDL tự động chặn lệnh trái phép tùy theo vai trò (<code>db_admin</code>, <code>db_teacher</code>, <code>db_student</code>):</p>
                <form method="POST" action="?controller=report&action=testRbac" class="d-flex flex-wrap gap-2 mb-3">
                    <button type="submit" name="probe" value="read_users" class="btn btn-sm btn-outline-secondary">Thử SELECT bảng <code>users</code></button>
                    <button type="submit" name="probe" value="read_audit" class="btn btn-sm btn-outline-secondary">Thử SELECT bảng <code>audit_logs</code></button>
                    <button type="submit" name="probe" value="delete_grades" class="btn btn-sm btn-outline-danger">Thử DELETE trên <code>grades</code></button>
                    <button type="submit" name="probe" value="delete_student" class="btn btn-sm btn-outline-danger">Thử DELETE trên <code>students</code></button>
                </form>
                <?php if (!empty($rbacResult)): ?>
                    <div class="alert <?= $rbacResult['allowed'] ? 'alert-info' : 'alert-warning' ?> mb-0 small">
                        <div><strong>SQL:</strong> <code><?= htmlspecialchars($rbacResult['sql']) ?></code></div>
                        <div class="mt-1"><strong>Kết quả:</strong> <?= htmlspecialchars($rbacResult['message']) ?></div>
                    </div>
                <?php endif; ?>
            </div>

            <!-- 5. AUDIT LOGS (ADMIN ONLY) -->
            <?php if ($isAdmin): ?>
            <div class="dbms-card">
                <div class="section-title"><i class="bi bi-clock-history text-secondary"></i> 6. Nhật ký kiểm toán hệ thống (View: <code>v_audit_log_report</code> &amp; Trigger <code>trg_grades_after_update_log</code>)</div>
                <div class="table-responsive">
                    <table class="table table-sm table-hover align-middle mb-0 small">
                        <thead class="table-light">
                            <tr>
                                <th>Thời gian</th>
                                <th>Bảng</th>
                                <th>Hành động</th>
                                <th>Giá trị cũ</th>
                                <th>Giá trị mới</th>
                                <th>Người thực hiện</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($auditLogs as $log): ?>
                                <tr>
                                    <td class="text-nowrap"><?= htmlspecialchars($log['changed_at']) ?></td>
                                    <td><code><?= htmlspecialchars($log['table_name']) ?></code></td>
                                    <td><span class="badge bg-secondary-subtle text-dark"><?= htmlspecialchars($log['action']) ?></span></td>
                                    <td><?= htmlspecialchars($log['old_value'] ?? '-') ?></td>
                                    <td><?= htmlspecialchars($log['new_value'] ?? '-') ?></td>
                                    <td><?= htmlspecialchars($log['actor_name']) ?> <small class="text-muted">(<?= htmlspecialchars($log['actor_role']) ?>)</small></td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            </div>
            <?php endif; ?>
        </main>
    </div>
</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
