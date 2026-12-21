<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Thống kê &amp; Báo cáo - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<?php
    $isAdmin            = (($_SESSION['user_role'] ?? '') === 'admin');
    $totalClasses       = count($classes);
    $totalStudentsCount = count($students);
    $avgAllGpa          = 0;
    $gradedCount        = 0;
    foreach ($gpaRanking as $item) {
        if ((int)$item['graded_subjects'] > 0) {
            $avgAllGpa += (float)$item['gpa'];
            $gradedCount++;
        }
    }
    $avgAllGpa          = $gradedCount > 0 ? round($avgAllGpa / $gradedCount, 2) : 0;
    $totalSubjectsCount = count($subjectStats);
?>
<div class="dashboard">
    <?php $activeMenu = 'report'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <header class="top-header">
            <h5 class="header-title">Thống kê &amp; Báo cáo</h5>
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
                    <h2>Thống kê &amp; Báo cáo Đào tạo</h2>
                    <p><?= $isAdmin ? 'Tổng hợp kết quả học tập, xếp hạng GPA, nghiệp vụ học vụ và nhật ký hoạt động của toàn trường.' : 'Theo dõi kết quả học tập, xếp hạng GPA các lớp bạn phụ trách và nhập điểm nhanh theo lớp.' ?></p>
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

            <!-- TAB BAR -->
            <div class="report-tabs" role="tablist">
                <button type="button" class="report-tab-btn active" data-tab="tab-stats">
                    <i class="bi bi-graph-up-arrow"></i>
                    <span>Thống kê &amp; Xếp hạng</span>
                </button>
                <button type="button" class="report-tab-btn" data-tab="tab-ops">
                    <i class="bi bi-briefcase"></i>
                    <span><?= $isAdmin ? 'Phân công &amp; Nghiệp vụ học vụ' : 'Nhập điểm hàng loạt' ?></span>
                </button>
                <?php if ($isAdmin): ?>
                <button type="button" class="report-tab-btn" data-tab="tab-audit">
                    <i class="bi bi-clock-history"></i>
                    <span>Nhật ký hệ thống</span>
                    <span class="badge bg-light text-dark ms-1"><?= count($auditLogs) ?></span>
                </button>
                <?php endif; ?>
            </div>

            <!-- ============================================================
                 TAB 1: THONG KE & XEP HANG
                 ============================================================ -->
            <div id="tab-stats" class="tab-pane-custom active">
                <div class="kpi-grid">
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label"><?= $isAdmin ? 'Tổng số lớp' : 'Lớp phụ trách' ?></div>
                            <div class="kpi-value"><?= $totalClasses ?></div>
                        </div>
                        <div class="kpi-icon purple"><i class="bi bi-diagram-3-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label"><?= $isAdmin ? 'Tổng sinh viên' : 'Sinh viên phụ trách' ?></div>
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
                            <div class="kpi-label">Môn học thống kê</div>
                            <div class="kpi-value"><?= $totalSubjectsCount ?></div>
                        </div>
                        <div class="kpi-icon amber"><i class="bi bi-journal-bookmark-fill"></i></div>
                    </div>
                </div>

                <!-- Bao cao tong hop lop -->
                <div class="table-card">
                    <div class="table-card-header">
                        <h4 class="table-card-title">
                            <i class="bi bi-bar-chart-fill text-primary"></i>
                            <span>Báo cáo tổng hợp theo Lớp &amp; Học kỳ</span>
                        </h4>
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

                <!-- Xep hang GPA & Thong ke Mon hoc -->
                <div class="row g-3">
                    <div class="col-lg-7">
                        <div class="table-card mb-0">
                            <div class="table-card-header">
                                <h4 class="table-card-title">
                                    <i class="bi bi-trophy-fill text-warning"></i>
                                    <span>Bảng xếp hạng GPA sinh viên</span>
                                </h4>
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
                 TAB 2: PHAN CONG & NGHIEP VU HOC VU
                 ============================================================ -->
            <div id="tab-ops" class="tab-pane-custom">
                <div class="row g-3 mb-3">
                    <!-- Nhap diem hang loat -->
                    <div class="<?= $isAdmin ? 'col-lg-6' : 'col-12' ?>">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#ede9fe; color:#6d28d9;"><i class="bi bi-file-earmark-spreadsheet-fill"></i></span>
                                    <h5 class="op-title">Nhập điểm hàng loạt</h5>
                                </div>
                            </div>
                            <p class="op-desc">Nhập nhanh điểm cho nhiều sinh viên cùng lúc theo định dạng <code>MaSV:Diem</code> (ngăn cách bằng dấu <code>;</code>). Nếu có dòng lỗi, hệ thống sẽ tự động hủy toàn bộ để đảm bảo dữ liệu nhất quán.</p>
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
                                <input type="text" name="payload" class="form-control form-control-sm mb-3" style="border-radius: 10px;" placeholder="Ví dụ: SV001:8.5;SV002:9.0" required>
                                <button type="submit" class="btn-purple-solid"><i class="bi bi-cloud-upload me-1"></i>Lưu bảng điểm</button>
                            </form>
                        </div>
                    </div>

                    <?php if ($isAdmin): ?>
                    <!-- Chuyen lop sinh vien -->
                    <div class="col-lg-6">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#e0f2fe; color:#0284c7;"><i class="bi bi-arrow-left-right"></i></span>
                                    <h5 class="op-title">Chuyển lớp sinh viên</h5>
                                </div>
                            </div>
                            <p class="op-desc">Chuyển sinh viên sang lớp mới đồng thời kiểm tra giới hạn sĩ số, cập nhật sĩ số hai lớp và lưu nhật ký thay đổi.</p>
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
                                <button type="submit" class="btn-purple-solid"><i class="bi bi-arrow-left-right me-1"></i>Xác nhận chuyển lớp</button>
                            </form>
                        </div>
                    </div>

                    <!-- Chot & khoa diem hoc ky -->
                    <div class="col-lg-6">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#fef3c7; color:#d97706;"><i class="bi bi-lock-fill"></i></span>
                                    <h5 class="op-title">Chốt &amp; Khóa điểm học kỳ</h5>
                                </div>
                            </div>
                            <p class="op-desc">Sau khi chốt sổ điểm học kỳ, toàn bộ bản ghi điểm sẽ chuyển sang trạng thái đã khóa và không thể chỉnh sửa.</p>
                            <form method="POST" action="?controller=report&action=lockSemester" class="mt-auto d-flex gap-2">
                                <input type="text" name="semester" class="form-control form-control-sm" style="border-radius: 10px;" value="2025-1" required>
                                <button type="submit" class="btn btn-sm btn-warning fw-semibold text-nowrap px-3" style="border-radius: 10px;" onclick="return confirm('Xác nhận khóa toàn bộ điểm học kỳ này?')">
                                    <i class="bi bi-lock-fill me-1"></i>Khóa điểm
                                </button>
                            </form>
                        </div>
                    </div>

                    <!-- Phan cong giang day -->
                    <div class="col-lg-6">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#dcfce7; color:#16a34a;"><i class="bi bi-person-workspace"></i></span>
                                    <h5 class="op-title">Phân công giảng dạy</h5>
                                </div>
                            </div>
                            <p class="op-desc">Phân công giảng viên phụ trách môn học theo lớp và học kỳ tương ứng.</p>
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

                    <!-- Dang ky sinh vien kem cap tai khoan -->
                    <div class="col-12">
                        <div class="op-card">
                            <div class="op-card-head">
                                <div class="d-flex align-items-center gap-2">
                                    <span class="op-icon" style="background:#fce7f3; color:#db2777;"><i class="bi bi-person-plus-fill"></i></span>
                                    <h5 class="op-title">Tiếp nhận sinh viên mới &amp; cấp tài khoản</h5>
                                </div>
                            </div>
                            <p class="op-desc">Tạo hồ sơ sinh viên, xếp vào lớp học và cấp tài khoản đăng nhập Cổng Sinh viên trong cùng một thao tác.</p>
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
                        <h4 class="table-card-title"><i class="bi bi-calendar2-week text-primary"></i><span><?= $isAdmin ? 'Danh sách phân công giảng dạy' : 'Lịch phân công giảng dạy của bạn' ?></span></h4>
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
                 TAB 3: NHAT KY HE THONG (ADMIN ONLY)
                 ============================================================ -->
            <?php if ($isAdmin): ?>
            <div id="tab-audit" class="tab-pane-custom">
                <div class="table-card mb-0">
                    <div class="table-card-header">
                        <h4 class="table-card-title">
                            <i class="bi bi-clock-history text-primary"></i>
                            <span>Nhật ký hoạt động hệ thống</span>
                        </h4>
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
        </main>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script>
    const tabBtns  = document.querySelectorAll('.report-tab-btn');
    const tabPanes = document.querySelectorAll('.tab-pane-custom');

    function syncSidebarActive(tabId) {
        const sidebarLinks = document.querySelectorAll('.sidebar .menu-link');
        sidebarLinks.forEach(link => {
            const href = link.getAttribute('href') || '';
            if (href.includes('controller=report')) {
                link.classList.toggle('active', href.endsWith('#' + tabId));
            }
        });
    }

    function activateTab(tabId) {
        const targetBtn  = document.querySelector(`.report-tab-btn[data-tab="${tabId}"]`);
        const targetPane = document.getElementById(tabId);
        if (!targetBtn || !targetPane) return;

        tabBtns.forEach(b => b.classList.remove('active'));
        tabPanes.forEach(p => p.classList.remove('active'));
        targetBtn.classList.add('active');
        targetPane.classList.add('active');
        syncSidebarActive(tabId);
    }

    tabBtns.forEach(btn => {
        btn.addEventListener('click', () => {
            const id = btn.getAttribute('data-tab');
            activateTab(id);
            history.replaceState(null, '', '#' + id);
        });
    });

    function handleHash() {
        const hash = window.location.hash.replace('#', '');
        const map = { transactions: 'tab-ops', audit: 'tab-audit', stats: 'tab-stats' };
        activateTab(map[hash] || hash || 'tab-stats');
    }

    window.addEventListener('hashchange', handleHash);
    handleHash();
</script>
</body>
</html>
