<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Báo cáo &amp; HQTCSDL - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<?php
    $isAdmin      = (($_SESSION['user_role'] ?? '') === 'admin');
    $totalClasses = count($classes);
    $totalStudentsCount = count($students);
    $avgAllGpa    = 0;
    $gradedCount  = 0;
    foreach ($gpaRanking as $item) {
        if ((int)$item['graded_subjects'] > 0) {
            $avgAllGpa += (float)$item['gpa'];
            $gradedCount++;
        }
    }
    $avgAllGpa = $gradedCount > 0 ? round($avgAllGpa / $gradedCount, 2) : 0;
    $totalSubjectsCount = count($subjectStats);
?>
<div class="dashboard">
    <!-- SIDEBAR -->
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
            <a href="?controller=report&action=index" class="menu-link active"><i class="bi bi-bar-chart-steps"></i><span>Báo cáo &amp; HQTCSDL</span></a>
        </nav>
    </aside>

    <!-- MAIN AREA -->
    <div class="main-area">
        <header class="top-header">
            <h5 class="header-title">Báo cáo &amp; Nghiệp vụ Học vụ</h5>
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
            <!-- PAGE BANNER -->
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2>Trung tâm Báo cáo &amp; HQTCSDL</h2>
                    <p>Thống kê đào tạo, xử lý nghiệp vụ Transaction ACID, nhật ký kiểm toán và phân quyền bảo mật RBAC.</p>
                </div>
                <div class="db-pill" title="Tài khoản MariaDB/MySQL đang thực thi truy vấn">
                    <span class="live-dot"></span>
                    <i class="bi bi-database-lock"></i>
                    <span>DB User: <strong><?= htmlspecialchars($activeDbUser ?? 'N/A') ?></strong></span>
                </div>
            </div>

            <!-- FLASH ALERTS -->
            <?php if (!empty($flashSuccess)): ?>
                <div class="alert alert-success alert-dismissible fade show border-0 shadow-sm mb-3" style="border-radius: 12px;" role="alert">
                    <i class="bi bi-check-circle-fill me-2"></i><?= htmlspecialchars($flashSuccess) ?>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>
            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger alert-dismissible fade show border-0 shadow-sm mb-3" style="border-radius: 12px;" role="alert">
                    <i class="bi bi-exclamation-triangle-fill me-2"></i><?= htmlspecialchars($flashError) ?>
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            <?php endif; ?>

            <!-- TAB BAR (4 PHAN KHU TACH BACH) -->
            <div class="report-tabs" role="tablist">
                <button type="button" class="report-tab-btn active" data-tab="tab-stats">
                    <i class="bi bi-graph-up-arrow"></i>
                    <span>Thống kê &amp; Xếp hạng</span>
                </button>
                <button type="button" class="report-tab-btn" data-tab="tab-ops">
                    <i class="bi bi-arrow-repeat"></i>
                    <span>Nghiệp vụ Transaction</span>
                </button>
                <?php if ($isAdmin): ?>
                <button type="button" class="report-tab-btn" data-tab="tab-audit">
                    <i class="bi bi-clock-history"></i>
                    <span>Nhật ký hệ thống</span>
                    <span class="badge bg-light text-dark ms-1"><?= count($auditLogs) ?></span>
                </button>
                <?php endif; ?>
                <button type="button" class="report-tab-btn" data-tab="tab-rbac">
                    <i class="bi bi-shield-lock"></i>
                    <span>Bảo mật &amp; Phân quyền</span>
                </button>
            </div>

            <!-- ============================================================
                 TAB 1: THONG KE & XEP HANG (Views + SP + Functions)
                 ============================================================ -->
            <div id="tab-stats" class="tab-pane-custom active">
                <div class="kpi-grid">
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Tổng số lớp</div>
                            <div class="kpi-value"><?= $totalClasses ?></div>
                        </div>
                        <div class="kpi-icon purple"><i class="bi bi-diagram-3-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Tổng sinh viên</div>
                            <div class="kpi-value"><?= $totalStudentsCount ?></div>
                        </div>
                        <div class="kpi-icon blue"><i class="bi bi-people-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">GPA trung bình</div>
                            <div class="kpi-value"><?= number_format($avgAllGpa, 2) ?></div>
                        </div>
                        <div class="kpi-icon green"><i class="bi bi-award-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Môn học quản lý</div>
                            <div class="kpi-value"><?= $totalSubjectsCount ?></div>
                        </div>
                        <div class="kpi-icon amber"><i class="bi bi-journal-bookmark-fill"></i></div>
                    </div>
                </div>

                <!-- Bo loc bao cao -->
                <div class="table-card">
                    <div class="table-card-header">
                        <h4 class="table-card-title">
                            <i class="bi bi-bar-chart-fill text-primary"></i>
                            <span>Báo cáo tổng hợp theo Lớp &amp; Học kỳ</span>
                        </h4>
                        <span class="sql-tag">SP: sp_get_class_report</span>
                    </div>
                    <div class="p-3 border-bottom bg-light-subtle">
                        <form method="GET" action="" class="row g-2 align-items-end">
                            <input type="hidden" name="controller" value="report">
                            <input type="hidden" name="action" value="index">
                            <div class="col-md-4 col-sm-6">
                                <label class="form-label small fw-semibold mb-1 text-secondary">Lớp học</label>
                                <select name="class_id" class="form-select form-select-sm" style="border-radius: 10px; height: 38px;">
                                    <option value="0">-- Tất cả các lớp --</option>
                                    <?php foreach ($classes as $c): ?>
                                        <option value="<?= (int)$c['id'] ?>" <?= ($selectedClassId == $c['id']) ? 'selected' : '' ?>>
                                            <?= htmlspecialchars($c['class_code'] . ' — ' . $c['class_name']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)
                                        </option>
                                    <?php endforeach; ?>
                                </select>
                            </div>
                            <div class="col-md-3 col-sm-6">
                                <label class="form-label small fw-semibold mb-1 text-secondary">Học kỳ</label>
                                <input type="text" name="semester" class="form-control form-control-sm" style="border-radius: 10px; height: 38px;" value="<?= htmlspecialchars($selectedSemester) ?>" placeholder="2025-1">
                            </div>
                            <div class="col-md-5 d-flex gap-2">
                                <button type="submit" class="btn-purple-solid"><i class="bi bi-funnel-fill me-1"></i>Lọc báo cáo</button>
                                <?php if ($selectedClassId > 0 || $selectedSemester !== '2025-1'): ?>
                                    <a href="?controller=report&action=index" class="btn btn-sm btn-outline-secondary d-inline-flex align-items-center" style="border-radius: 10px;">Đặt lại</a>
                                <?php endif; ?>
                            </div>
                        </form>
                    </div>
                    <div class="table-responsive">
                        <table class="table-custom">
                            <thead>
                                <tr>
                                    <th>Mã lớp</th>
                                    <th>Tên lớp</th>
                                    <th>Sĩ số</th>
                                    <th class="text-center">Lượt điểm</th>
                                    <th class="text-center">Điểm TB</th>
                                    <th class="text-center">Giỏi (&ge;8)</th>
                                    <th class="text-center">Đạt (&ge;4)</th>
                                    <th class="text-center">Trượt (&lt;4)</th>
                                </tr>
                            </thead>
                            <tbody>
                                <?php foreach ($classReports as $cr):
                                    $pct = ((int)$cr['max_students'] > 0) ? min(100, round(((int)$cr['current_students'] / (int)$cr['max_students']) * 100)) : 0;
                                ?>
                                    <tr>
                                        <td><span class="badge-code"><?= htmlspecialchars($cr['class_code']) ?></span></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($cr['class_name']) ?></td>
                                        <td>
                                            <div class="d-flex align-items-center gap-2">
                                                <span class="fw-semibold small"><?= (int)$cr['current_students'] ?>/<?= (int)$cr['max_students'] ?></span>
                                                <div class="mini-progress"><div class="mini-progress-bar" style="width: <?= $pct ?>%;"></div></div>
                                            </div>
                                        </td>
                                        <td class="text-center"><?= (int)$cr['total_grade_entries'] ?></td>
                                        <td class="text-center fw-bold" style="color:#6d28d9;"><?= htmlspecialchars((string)$cr['avg_score']) ?></td>
                                        <td class="text-center text-success fw-bold"><?= (int)$cr['excellent_count'] ?></td>
                                        <td class="text-center"><?= (int)$cr['passed_count'] ?></td>
                                        <td class="text-center text-danger fw-bold"><?= (int)$cr['failed_count'] ?></td>
                                    </tr>
                                <?php endforeach; ?>
                            </tbody>
                        </table>
                    </div>
                </div>

                <!-- 2 cot: Xep hang GPA & Thong ke Mon hoc -->
                <div class="row g-3">
                    <div class="col-lg-7">
                        <div class="table-card mb-0">
                            <div class="table-card-header">
                                <h4 class="table-card-title">
                                    <i class="bi bi-trophy-fill text-warning"></i>
                                    <span>Bảng xếp hạng GPA sinh viên</span>
                                </h4>
                                <span class="sql-tag">View: v_student_gpa_ranking</span>
                            </div>
                            <div class="table-responsive">
                                <table class="table-custom">
                                    <thead>
                                        <tr>
                                            <th class="text-center">#</th>
                                            <th>Mã SV</th>
                                            <th>Họ và tên</th>
                                            <th>Lớp</th>
                                            <th class="text-center">TC</th>
                                            <th class="text-center">GPA</th>
                                            <th class="text-center">Xếp loại</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <?php $idx = 1; foreach ($gpaRanking as $r):
                                            $rankClass = match ($r['academic_rank']) {
                                                'Xuất sắc' => 'rank-xs',
                                                'Giỏi'     => 'rank-g',
                                                'Khá'      => 'rank-k',
                                                'Yếu'      => 'rank-y',
                                                default    => 'rank-tb',
                                            };
                                        ?>
                                            <tr>
                                                <td class="text-center fw-bold text-muted"><?= $idx++ ?></td>
                                                <td><span class="badge-code"><?= htmlspecialchars($r['student_code']) ?></span></td>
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
                        <div class="table-card mb-0">
                            <div class="table-card-header">
                                <h4 class="table-card-title">
                                    <i class="bi bi-journal-check text-success"></i>
                                    <span>Thống kê môn học</span>
                                </h4>
                                <span class="sql-tag">View: v_subject_statistics</span>
                            </div>
                            <div class="table-responsive">
                                <table class="table-custom">
                                    <thead>
                                        <tr>
                                            <th>Môn học</th>
                                            <th class="text-center">SL</th>
                                            <th class="text-center">TB</th>
                                            <th>Qua môn</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <?php foreach ($subjectStats as $st): ?>
                                            <tr>
                                                <td>
                                                    <div class="fw-semibold"><?= htmlspecialchars($st['name']) ?></div>
                                                    <small class="text-muted"><?= htmlspecialchars($st['code']) ?> • <?= (int)$st['credits'] ?> tín chỉ</small>
                                                </td>
                                                <td class="text-center"><?= (int)$st['student_count'] ?></td>
                                                <td class="text-center fw-bold"><?= htmlspecialchars((string)$st['avg_score']) ?></td>
                                                <td>
                                                    <div class="d-flex align-items-center gap-2">
                                                        <span class="small fw-bold text-success"><?= htmlspecialchars((string)$st['pass_rate']) ?>%</span>
                                                        <div class="mini-progress" style="min-width: 48px;">
                                                            <div class="mini-progress-bar" style="width: <?= min(100, (float)$st['pass_rate']) ?>%; background: #10b981;"></div>
                                                        </div>
                                                    </div>
                                                </td>
                                            </tr>
                                        <?php endforeach; ?>
                                    </tbody>
                                </table>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- ============================================================
                 TAB 2: NGHIEP VU TRANSACTION (ACID) & PHAN CONG
                 ============================================================ -->
            <div id="tab-ops" class="tab-pane-custom">
                <div class="row g-3 mb-3">
                    <!-- TV3: Batch Import Grades -->
                    <div class="col-lg-6">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#ede9fe; color:#6d28d9;"><i class="bi bi-file-earmark-spreadsheet-fill"></i></span>
                                    <h5 class="op-title">Nhập điểm hàng loạt</h5>
                                </div>
                                <span class="sql-tag">sp_tx_batch_import_grades</span>
                            </div>
                            <p class="op-desc">Kiểm tra phân công giảng viên theo học kỳ. Chỉ cần 1 dòng sai mã SV hoặc điểm ngoài 0–10 sẽ tự động <strong>ROLLBACK</strong> toàn bộ.</p>
                            <form method="POST" action="?controller=report&action=batchImportGrades" class="mt-auto">
                                <div class="row g-2 mb-2">
                                    <div class="col-8">
                                        <select name="subject_id" class="form-select form-select-sm" style="border-radius: 10px;" required>
                                            <?php foreach ($subjects as $sub): ?>
                                                <option value="<?= (int)$sub->getId() ?>"><?= htmlspecialchars($sub->getCode() . ' — ' . $sub->getName()) ?></option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                    <div class="col-4">
                                        <input type="text" name="semester" class="form-control form-control-sm" style="border-radius: 10px;" value="2025-1" required>
                                    </div>
                                </div>
                                <input type="text" name="payload" class="form-control form-control-sm mb-3" style="border-radius: 10px;" placeholder="Định dạng: SV001:8.5;SV002:9.0" required>
                                <button type="submit" class="btn-purple-solid"><i class="bi bi-play-fill me-1"></i>Thực thi Transaction</button>
                            </form>
                        </div>
                    </div>

                    <?php if ($isAdmin): ?>
                    <!-- TV1: Transfer Class -->
                    <div class="col-lg-6">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#e0f2fe; color:#0284c7;"><i class="bi bi-arrow-left-right"></i></span>
                                    <h5 class="op-title">Chuyển lớp sinh viên</h5>
                                </div>
                                <span class="sql-tag">sp_tx_transfer_student_class</span>
                            </div>
                            <p class="op-desc">Khóa dòng <code>FOR UPDATE</code>, kiểm tra sĩ số tối đa lớp đích, cập nhật sĩ số qua Trigger và ghi Audit Log đồng bộ.</p>
                            <form method="POST" action="?controller=report&action=transferClass" class="mt-auto">
                                <div class="row g-2 mb-3">
                                    <div class="col-6">
                                        <label class="form-label small text-muted mb-1">Sinh viên</label>
                                        <select name="student_id" class="form-select form-select-sm" style="border-radius: 10px;" required>
                                            <?php foreach ($students as $sv): ?>
                                                <option value="<?= (int)$sv->getId() ?>"><?= htmlspecialchars($sv->getStudentCode() . ' — ' . $sv->getFullName()) ?> (<?= htmlspecialchars($sv->getClassName() ?? '') ?>)</option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                    <div class="col-6">
                                        <label class="form-label small text-muted mb-1">Chuyển sang lớp</label>
                                        <select name="new_class_id" class="form-select form-select-sm" style="border-radius: 10px;" required>
                                            <?php foreach ($classes as $c): ?>
                                                <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)</option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                </div>
                                <button type="submit" class="btn-purple-solid"><i class="bi bi-arrow-left-right me-1"></i>Chuyển lớp</button>
                            </form>
                        </div>
                    </div>

                    <!-- TV4: Lock Semester -->
                    <div class="col-lg-6">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#fef3c7; color:#d97706;"><i class="bi bi-lock-fill"></i></span>
                                    <h5 class="op-title">Chốt &amp; Khóa điểm học kỳ</h5>
                                </div>
                                <span class="sql-tag">sp_tx_lock_semester_grades</span>
                            </div>
                            <p class="op-desc">Chuyển trạng thái toàn bộ điểm học kỳ sang <code>locked</code>. Sau khi chốt, Trigger <code>trg_grades_before_update</code> sẽ chặn mọi sửa đổi.</p>
                            <form method="POST" action="?controller=report&action=lockSemester" class="mt-auto d-flex gap-2">
                                <input type="text" name="semester" class="form-control form-control-sm" style="border-radius: 10px;" value="2025-1" required>
                                <button type="submit" class="btn btn-sm btn-warning fw-semibold text-nowrap px-3" style="border-radius: 10px;" onclick="return confirm('Xác nhận khóa toàn bộ điểm học kỳ này?')">
                                    <i class="bi bi-lock-fill me-1"></i>Khóa điểm
                                </button>
                            </form>
                        </div>
                    </div>

                    <!-- TV2: Assign Teacher -->
                    <div class="col-lg-6">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#dcfce7; color:#16a34a;"><i class="bi bi-person-workspace"></i></span>
                                    <h5 class="op-title">Phân công giảng dạy</h5>
                                </div>
                                <span class="sql-tag">sp_assign_teacher_subject</span>
                            </div>
                            <p class="op-desc">Phân công giảng viên phụ trách môn học theo lớp và học kỳ (tự động kiểm tra trùng lặp).</p>
                            <form method="POST" action="?controller=report&action=assignTeacher" class="mt-auto">
                                <div class="row g-2 mb-3">
                                    <div class="col-5">
                                        <select name="teacher_id" class="form-select form-select-sm" style="border-radius: 10px;">
                                            <?php foreach ($teachers as $t): ?>
                                                <option value="<?= (int)$t['id'] ?>"><?= htmlspecialchars($t['teacher_code'] . ' — ' . $t['full_name']) ?></option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                    <div class="col-3">
                                        <select name="subject_id" class="form-select form-select-sm" style="border-radius: 10px;">
                                            <?php foreach ($subjects as $sub): ?>
                                                <option value="<?= (int)$sub->getId() ?>"><?= htmlspecialchars($sub->getCode()) ?></option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                    <div class="col-2">
                                        <select name="class_id" class="form-select form-select-sm" style="border-radius: 10px;">
                                            <?php foreach ($classes as $c): ?>
                                                <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code']) ?></option>
                                            <?php endforeach; ?>
                                        </select>
                                    </div>
                                    <div class="col-2">
                                        <input type="text" name="semester" class="form-control form-control-sm" style="border-radius: 10px;" value="2025-1" required>
                                    </div>
                                </div>
                                <button type="submit" class="btn-purple-solid"><i class="bi bi-plus-circle me-1"></i>Thêm phân công</button>
                            </form>
                        </div>
                    </div>

                    <!-- TV5: Register Student With Account -->
                    <div class="col-12">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#fce7f3; color:#db2777;"><i class="bi bi-person-plus-fill"></i></span>
                                    <h5 class="op-title">Đăng ký sinh viên mới kèm cấp tài khoản</h5>
                                </div>
                                <span class="sql-tag">sp_tx_register_student_with_account</span>
                            </div>
                            <p class="op-desc">Tạo đồng bộ tài khoản <code>users</code> + hồ sơ <code>students</code> + cập nhật sĩ số lớp + ghi <code>audit_logs</code> trong 1 Transaction duy nhất; trùng email/mã SV hoặc lớp đầy sẽ <strong>ROLLBACK</strong> toàn bộ.</p>
                            <form method="POST" action="?controller=report&action=registerStudent" class="row g-2">
                                <div class="col-md-2">
                                    <input type="text" name="student_code" class="form-control form-control-sm" style="border-radius: 10px;" placeholder="Mã SV (SV006)" required>
                                </div>
                                <div class="col-md-3">
                                    <input type="text" name="full_name" class="form-control form-control-sm" style="border-radius: 10px;" placeholder="Họ và tên sinh viên" required>
                                </div>
                                <div class="col-md-3">
                                    <input type="email" name="email" class="form-control form-control-sm" style="border-radius: 10px;" placeholder="Email đăng nhập" required>
                                </div>
                                <div class="col-md-2">
                                    <input type="password" name="password" class="form-control form-control-sm" style="border-radius: 10px;" value="student123" required>
                                </div>
                                <div class="col-md-2">
                                    <select name="class_id" class="form-select form-select-sm" style="border-radius: 10px;" required>
                                        <?php foreach ($classes as $c): ?>
                                            <option value="<?= (int)$c['id'] ?>"><?= htmlspecialchars($c['class_code']) ?> (<?= (int)$c['current_students'] ?>/<?= (int)$c['max_students'] ?>)</option>
                                        <?php endforeach; ?>
                                    </select>
                                </div>
                                <div class="col-md-2">
                                    <input type="text" name="phone" class="form-control form-control-sm" style="border-radius: 10px;" placeholder="Số điện thoại">
                                </div>
                                <div class="col-md-2">
                                    <input type="date" name="date_of_birth" class="form-control form-control-sm" style="border-radius: 10px;">
                                </div>
                                <div class="col-md-2">
                                    <select name="gender" class="form-select form-select-sm" style="border-radius: 10px;">
                                        <option value="Nam">Nam</option>
                                        <option value="Nữ">Nữ</option>
                                    </select>
                                </div>
                                <div class="col-md-6">
                                    <button type="submit" class="btn-purple-solid"><i class="bi bi-person-check-fill me-1"></i>Tạo sinh viên &amp; tài khoản</button>
                                </div>
                            </form>
                        </div>
                    </div>
                    <?php endif; ?>
                </div>

                <!-- Danh sach phan cong hien tai -->
                <div class="table-card mb-0">
                    <div class="table-card-header">
                        <h4 class="table-card-title"><i class="bi bi-calendar2-week text-primary"></i><span>Danh sách phân công giảng dạy hiện tại</span></h4>
                        <span class="sql-tag">teaching_assignments</span>
                    </div>
                    <div class="table-responsive">
                        <table class="table-custom">
                            <thead>
                                <tr>
                                    <th>Học kỳ</th>
                                    <th>Giảng viên</th>
                                    <th>Môn học</th>
                                    <th>Lớp phụ trách</th>
                                </tr>
                            </thead>
                            <tbody>
                                <?php foreach ($assignments as $as): ?>
                                    <tr>
                                        <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($as['semester']) ?></span></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($as['teacher_code'] . ' — ' . $as['teacher_name']) ?></td>
                                        <td><span class="badge-code me-1"><?= htmlspecialchars($as['subject_code']) ?></span> <?= htmlspecialchars($as['subject_name']) ?></td>
                                        <td><?= htmlspecialchars($as['class_code'] . ' — ' . $as['class_name']) ?></td>
                                    </tr>
                                <?php endforeach; ?>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- ============================================================
                 TAB 3: NHAT KY KIEM TOAN HE THONG (ADMIN ONLY)
                 ============================================================ -->
            <?php if ($isAdmin): ?>
            <div id="tab-audit" class="tab-pane-custom">
                <div class="table-card mb-0">
                    <div class="table-card-header">
                        <h4 class="table-card-title">
                            <i class="bi bi-clock-history text-primary"></i>
                            <span>Nhật ký kiểm toán hệ thống (Audit Logs)</span>
                        </h4>
                        <span class="sql-tag">View: v_audit_log_report</span>
                    </div>
                    <div class="table-responsive">
                        <table class="table-custom">
                            <thead>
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
                                        <td class="text-nowrap text-muted small"><?= htmlspecialchars($log['changed_at']) ?></td>
                                        <td><code><?= htmlspecialchars($log['table_name']) ?></code></td>
                                        <td><span class="badge-code"><?= htmlspecialchars($log['action']) ?></span></td>
                                        <td class="small text-muted"><?= htmlspecialchars($log['old_value'] ?? '—') ?></td>
                                        <td class="small fw-semibold"><?= htmlspecialchars($log['new_value'] ?? '—') ?></td>
                                        <td>
                                            <span class="fw-semibold"><?= htmlspecialchars($log['actor_name']) ?></span>
                                            <small class="text-muted">(<?= htmlspecialchars($log['actor_role']) ?>)</small>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
            <?php endif; ?>

            <!-- ============================================================
                 TAB 4: BAO MAT & PHAN QUYEN RBAC
                 ============================================================ -->
            <div id="tab-rbac" class="tab-pane-custom">
                <div class="table-card">
                    <div class="table-card-header">
                        <h4 class="table-card-title"><i class="bi bi-shield-check text-primary"></i><span>Ma trận phân quyền 2 lớp (MariaDB Roles + PHP RBAC)</span></h4>
                        <span class="sql-tag">CREATE ROLE / GRANT</span>
                    </div>
                    <div class="table-responsive">
                        <table class="table-custom">
                            <thead>
                                <tr>
                                    <th>Vai trò / Tài khoản MySQL</th>
                                    <th class="text-center">Quản lý SV &amp; Môn</th>
                                    <th class="text-center">Nhập/Sửa điểm</th>
                                    <th class="text-center">Xóa dữ liệu</th>
                                    <th class="text-center">Đọc <code>users</code> &amp; <code>audit_logs</code></th>
                                </tr>
                            </thead>
                            <tbody>
                                <tr>
                                    <td><strong>Admin</strong> <code class="ms-1">db_admin</code></td>
                                    <td class="text-center text-success fw-bold"><i class="bi bi-check-circle-fill"></i> Toàn quyền</td>
                                    <td class="text-center text-success fw-bold"><i class="bi bi-check-circle-fill"></i> Toàn quyền</td>
                                    <td class="text-center text-success fw-bold"><i class="bi bi-check-circle-fill"></i> Có</td>
                                    <td class="text-center text-success fw-bold"><i class="bi bi-check-circle-fill"></i> Có</td>
                                </tr>
                                <tr>
                                    <td><strong>Giảng viên</strong> <code class="ms-1">db_teacher</code></td>
                                    <td class="text-center text-primary fw-semibold"><i class="bi bi-eye-fill"></i> Chỉ xem</td>
                                    <td class="text-center text-success fw-bold"><i class="bi bi-check-circle-fill"></i> Lớp phụ trách</td>
                                    <td class="text-center text-danger fw-bold"><i class="bi bi-x-circle-fill"></i> Bị chặn</td>
                                    <td class="text-center text-danger fw-bold"><i class="bi bi-x-circle-fill"></i> Bị chặn</td>
                                </tr>
                                <tr>
                                    <td><strong>Sinh viên</strong> <code class="ms-1">db_student</code></td>
                                    <td class="text-center text-danger fw-bold"><i class="bi bi-x-circle-fill"></i> Bị chặn</td>
                                    <td class="text-center text-primary fw-semibold"><i class="bi bi-person-badge"></i> Chỉ xem điểm của mình</td>
                                    <td class="text-center text-danger fw-bold"><i class="bi bi-x-circle-fill"></i> Bị chặn</td>
                                    <td class="text-center text-danger fw-bold"><i class="bi bi-x-circle-fill"></i> Bị chặn</td>
                                </tr>
                            </tbody>
                        </table>
                    </div>
                </div>

                <div class="table-card mb-0">
                    <div class="table-card-header">
                        <h4 class="table-card-title"><i class="bi bi-terminal-fill text-danger"></i><span>Kiểm thử phân quyền trực tiếp trên tài khoản <code><?= htmlspecialchars($activeDbUser ?? 'N/A') ?></code></span></h4>
                    </div>
                    <div class="p-4">
                        <p class="small text-muted mb-3">Bấm thử các lệnh SQL bên dưới để kiểm chứng cơ chế chặn quyền thực tế ngay tại tầng MariaDB:</p>
                        <form method="POST" action="?controller=report&action=testRbac" class="d-flex flex-wrap gap-2 mb-3">
                            <button type="submit" name="probe" value="read_users" class="btn btn-sm btn-outline-secondary" style="border-radius: 10px;">Thử SELECT bảng <code>users</code></button>
                            <button type="submit" name="probe" value="read_audit" class="btn btn-sm btn-outline-secondary" style="border-radius: 10px;">Thử SELECT bảng <code>audit_logs</code></button>
                            <button type="submit" name="probe" value="delete_grades" class="btn btn-sm btn-outline-danger" style="border-radius: 10px;">Thử DELETE trên <code>grades</code></button>
                            <button type="submit" name="probe" value="delete_student" class="btn btn-sm btn-outline-danger" style="border-radius: 10px;">Thử DELETE trên <code>students</code></button>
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
            </div>
        </main>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script>
    const tabBtns  = document.querySelectorAll('.report-tab-btn');
    const tabPanes = document.querySelectorAll('.tab-pane-custom');

    function activateTab(tabId) {
        const targetBtn = document.querySelector(`.report-tab-btn[data-tab="${tabId}"]`);
        const targetPane = document.getElementById(tabId);
        if (!targetBtn || !targetPane) return;

        tabBtns.forEach(b => b.classList.remove('active'));
        tabPanes.forEach(p => p.classList.remove('active'));
        targetBtn.classList.add('active');
        targetPane.classList.add('active');
    }

    tabBtns.forEach(btn => {
        btn.addEventListener('click', () => {
            const id = btn.getAttribute('data-tab');
            activateTab(id);
            history.replaceState(null, '', '#' + id);
        });
    });

    const hash = window.location.hash.replace('#', '');
    if (hash) {
        const map = { transactions: 'tab-ops', rbac: 'tab-rbac', audit: 'tab-audit' };
        activateTab(map[hash] || hash);
    }
</script>
</body>
</html>
