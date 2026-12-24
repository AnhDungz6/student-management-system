<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Tổng quan - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<?php $role = $_SESSION['user_role'] ?? 'admin'; ?>
<div class="dashboard">
    <?php $activeMenu = 'home'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <?php
            $headerTitle = ($role === 'student') ? 'Tổng quan học tập' : 'Tổng quan';
            include APP_ROOT . '/app/views/layouts/header.php';
        ?>

        <main class="content">
            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger border-0 shadow-sm mb-3" style="border-radius:12px;">
                    <i class="bi bi-exclamation-triangle-fill me-2"></i><?= htmlspecialchars($flashError) ?>
                </div>
            <?php endif; ?>

            <!-- ============================================================
                 1. ADMIN DASHBOARD
                 ============================================================ -->
            <?php if ($role === 'admin'): ?>
                <div class="page-banner">
                    <div class="page-banner-title">
                        <h2>Xin chào, <?= htmlspecialchars($_SESSION['user_name'] ?? 'Quản trị viên') ?></h2>
                        <p>Theo dõi hồ sơ sinh viên, kết quả học tập và hoạt động học vụ trong khoa.</p>
                    </div>
                    <span class="badge-code" style="font-size:13px; padding:7px 14px;">
                        <i class="bi bi-building me-1"></i>Khoa Công nghệ thông tin
                    </span>
                </div>

                <!-- 4 KPI Cards -->
                <div class="kpi-grid">
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Sinh viên</div>
                            <div class="kpi-value"><?= count($students) ?></div>
                        </div>
                        <div class="kpi-icon purple"><i class="bi bi-people-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Giảng viên</div>
                            <div class="kpi-value"><?= count($teachers) ?></div>
                        </div>
                        <div class="kpi-icon blue"><i class="bi bi-person-workspace"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Lớp hành chính</div>
                            <div class="kpi-value"><?= count($classes) ?></div>
                        </div>
                        <div class="kpi-icon green"><i class="bi bi-building"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Môn học</div>
                            <div class="kpi-value"><?= count($subjects) ?></div>
                        </div>
                        <div class="kpi-icon amber"><i class="bi bi-journal-bookmark-fill"></i></div>
                    </div>
                </div>

                <!-- 2 Charts -->
                <div class="row g-3 mb-3">
                    <div class="col-lg-5">
                        <div class="table-card mb-0 h-100">
                            <div class="table-card-header">
                                <h4 class="table-card-title"><i class="bi bi-pie-chart-fill text-primary"></i><span>Biểu đồ xếp loại học lực</span></h4>
                            </div>
                            <div class="p-3 d-flex justify-content-center align-items-center" style="height:260px;">
                                <canvas id="adminRankChart"></canvas>
                            </div>
                        </div>
                    </div>
                    <div class="col-lg-7">
                        <div class="table-card mb-0 h-100">
                            <div class="table-card-header">
                                <h4 class="table-card-title"><i class="bi bi-bar-chart-fill text-success"></i><span>Tỷ lệ đạt theo môn học (%)</span></h4>
                            </div>
                            <div class="p-3" style="height:260px;">
                                <canvas id="adminPassChart"></canvas>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- Recent Activities + Quick Actions -->
                <div class="row g-3">
                    <div class="col-lg-7">
                        <div class="table-card mb-0 h-100">
                            <div class="table-card-header">
                                <h4 class="table-card-title"><i class="bi bi-clock-history text-primary"></i><span>Hoạt động gần đây</span></h4>
                                <a href="?controller=audit&action=index" class="small text-decoration-none fw-semibold" style="color:#6d28d9;">Xem tất cả &rarr;</a>
                            </div>
                            <div class="table-responsive">
                                <table class="table-custom">
                                    <thead>
                                        <tr>
                                            <th>Thời gian</th>
                                            <th>Thao tác</th>
                                            <th>Chi tiết</th>
                                            <th>Người thực hiện</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <?php foreach ($recentLogs as $log): ?>
                                            <tr>
                                                <td class="text-nowrap small text-muted"><?= date('d/m/Y H:i', strtotime($log['changed_at'])) ?></td>
                                                <td><span class="badge-code"><?= htmlspecialchars($log['action']) ?></span></td>
                                                <td class="small"><?= htmlspecialchars(mb_strimwidth((string)($log['new_value'] ?? ''), 0, 48, '...')) ?></td>
                                                <td class="small fw-semibold"><?= htmlspecialchars($log['actor_name']) ?></td>
                                            </tr>
                                        <?php endforeach; ?>
                                    </tbody>
                                </table>
                            </div>
                        </div>
                    </div>

                    <div class="col-lg-5">
                        <div class="op-card">
                            <h5 class="op-title mb-3"><i class="bi bi-lightning-charge-fill text-warning me-1"></i>Thao tác nhanh</h5>
                            <div class="d-grid gap-2">
                                <a href="?controller=addStudent" class="btn btn-outline-primary text-start d-flex align-items-center justify-content-between py-2 px-3" style="border-radius:12px;">
                                    <span><i class="bi bi-person-plus-fill me-2"></i>Thêm sinh viên mới</span>
                                    <i class="bi bi-chevron-right"></i>
                                </a>
                                <a href="?controller=assignment&action=index" class="btn btn-outline-primary text-start d-flex align-items-center justify-content-between py-2 px-3" style="border-radius:12px;">
                                    <span><i class="bi bi-person-workspace me-2"></i>Lớp học phần và phân công</span>
                                    <i class="bi bi-chevron-right"></i>
                                </a>
                                <a href="?controller=grade&action=index" class="btn btn-outline-primary text-start d-flex align-items-center justify-content-between py-2 px-3" style="border-radius:12px;">
                                    <span><i class="bi bi-star-fill me-2"></i>Quản lý điểm &amp; Chốt sổ</span>
                                    <i class="bi bi-chevron-right"></i>
                                </a>
                                <a href="?controller=account&action=index" class="btn btn-outline-primary text-start d-flex align-items-center justify-content-between py-2 px-3" style="border-radius:12px;">
                                    <span><i class="bi bi-person-gear me-2"></i>Quản lý tài khoản hệ thống</span>
                                    <i class="bi bi-chevron-right"></i>
                                </a>
                            </div>
                        </div>
                    </div>
                </div>

            <!-- ============================================================
                 2. TEACHER DASHBOARD
                 ============================================================ -->
            <?php elseif ($role === 'teacher'): ?>
                <div class="page-banner">
                    <div class="page-banner-title">
                        <h2>Xin chào, <?= htmlspecialchars($_SESSION['user_name'] ?? 'Giảng viên') ?></h2>
                        <p>Các học phần được phân công theo học kỳ.</p>
                    </div>
                    <span class="badge-code" style="font-size:13px; padding:7px 14px;">
                        <i class="bi bi-building me-1"></i>Khoa Công nghệ thông tin
                    </span>
                </div>

                <!-- 3 KPI Cards -->
                <div class="kpi-grid" style="grid-template-columns: repeat(3, minmax(0, 1fr));">
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Lớp học phần</div>
                            <div class="kpi-value"><?= count($classes) ?></div>
                        </div>
                        <div class="kpi-icon purple"><i class="bi bi-building"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Môn giảng dạy</div>
                            <div class="kpi-value"><?= count($subjects) ?></div>
                        </div>
                        <div class="kpi-icon blue"><i class="bi bi-book-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Sinh viên phụ trách</div>
                            <div class="kpi-value"><?= count($students) ?></div>
                        </div>
                        <div class="kpi-icon green"><i class="bi bi-people-fill"></i></div>
                    </div>
                </div>

                <!-- My Teaching Assignments -->
                <div class="table-card mb-0">
                    <div class="table-card-header">
                        <h4 class="table-card-title">
                            <i class="bi bi-calendar2-week-fill text-primary"></i>
                            <span>Phân công giảng dạy của tôi</span>
                        </h4>
                        <span class="badge bg-light text-secondary border"><?= count($assignments) ?> phân công</span>
                    </div>
                    <div class="table-responsive">
                        <table class="table-custom">
                            <thead>
                                <tr>
                                    <th>Môn học</th>
                                    <th>Lớp học phần</th>
                                    <th class="text-center">Học kỳ</th>
                                    <th class="text-center">Sĩ số</th>
                                    <th class="text-center">Thao tác</th>
                                </tr>
                            </thead>
                            <tbody>
                                <?php if (!empty($assignments)): ?>
                                    <?php foreach ($assignments as $as): ?>
                                        <tr>
                                            <td>
                                                <span class="badge-code me-1"><?= htmlspecialchars($as['subject_code']) ?></span>
                                                <span class="fw-semibold"><?= htmlspecialchars($as['subject_name']) ?></span>
                                            </td>
                                            <td><?= htmlspecialchars($as['class_code']) ?></td>
                                            <td class="text-center"><span class="badge bg-light text-dark border"><?= htmlspecialchars($as['semester']) ?></span></td>
                                            <td class="text-center fw-semibold"><?= (int)$as['current_students'] ?> SV</td>
                                            <td class="text-center">
                                                <div class="d-inline-flex gap-2">
                                                    <a href="?controller=grade&action=index&class=<?= urlencode($as['class_code']) ?>&subject_id=<?= (int)$as['subject_id'] ?>&semester=<?= urlencode($as['semester']) ?>"
                                                       class="btn-purple-solid text-decoration-none py-1 px-3" style="font-size:12.5px;">
                                                        <i class="bi bi-pencil-square me-1"></i>Nhập điểm
                                                    </a>
                                                    <a href="?controller=student&action=index&class_id=<?= (int)$as['section_id'] ?>"
                                                       class="btn btn-sm btn-outline-secondary" style="border-radius:10px; font-size:12.5px;">
                                                        <i class="bi bi-people me-1"></i>Xem SV
                                                    </a>
                                                </div>
                                            </td>
                                        </tr>
                                    <?php endforeach; ?>
                                <?php else: ?>
                                    <tr><td colspan="5" class="text-center text-muted py-4">Bạn chưa có lịch phân công giảng dạy nào trong học kỳ này.</td></tr>
                                <?php endif; ?>
                            </tbody>
                        </table>
                    </div>
                </div>

            <!-- ============================================================
                 3. STUDENT DASHBOARD
                 ============================================================ -->
            <?php else: ?>
                <div class="page-banner">
                    <div class="page-banner-title">
                        <h2>Xin chào, <?= htmlspecialchars($studentInfo['full_name'] ?? $_SESSION['user_name'] ?? 'Sinh viên') ?></h2>
                        <p>
                            <?php if (!empty($studentInfo)): ?>
                                <strong><?= htmlspecialchars($studentInfo['student_code']) ?></strong> • Lớp <strong><?= htmlspecialchars($studentInfo['class_code'] ?? '') ?></strong> • Khoa Công nghệ thông tin
                            <?php else: ?>
                                Theo dõi kết quả học tập, GPA tích lũy và tiến độ tín chỉ của bạn.
                            <?php endif; ?>
                        </p>
                    </div>
                    <a href="?controller=report&action=myGrades" class="btn-purple-solid text-decoration-none">
                        <i class="bi bi-journal-check me-1"></i>Xem bảng điểm chi tiết
                    </a>
                </div>

                <!-- 3 KPI Cards -->
                <div class="kpi-grid" style="grid-template-columns: repeat(3, minmax(0, 1fr));">
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">GPA tích lũy</div>
                            <div class="kpi-value" style="color:#6d28d9;"><?= htmlspecialchars((string)($studentInfo['gpa'] ?? '0.00')) ?></div>
                        </div>
                        <div class="kpi-icon purple"><i class="bi bi-award-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Tín chỉ tích lũy</div>
                            <div class="kpi-value"><?= (int)($studentInfo['earned_credits'] ?? 0) ?> <small class="fs-6 text-muted">TC</small></div>
                        </div>
                        <div class="kpi-icon blue"><i class="bi bi-journal-bookmark-fill"></i></div>
                    </div>
                    <div class="kpi-card">
                        <div>
                            <div class="kpi-label">Xếp loại học lực</div>
                            <div class="kpi-value" style="font-size:21px;"><?= htmlspecialchars($academicRank ?? 'Chưa có điểm') ?></div>
                        </div>
                        <div class="kpi-icon green"><i class="bi bi-trophy-fill"></i></div>
                    </div>
                </div>

                <!-- 2 Student Charts -->
                <div class="row g-3">
                    <div class="col-lg-7">
                        <div class="table-card mb-0 h-100">
                            <div class="table-card-header">
                                <h4 class="table-card-title"><i class="bi bi-graph-up text-primary"></i><span>Kết quả các học kỳ (GPA)</span></h4>
                            </div>
                            <div class="p-3" style="height:260px;">
                                <canvas id="studentSemChart"></canvas>
                            </div>
                        </div>
                    </div>
                    <div class="col-lg-5">
                        <div class="table-card mb-0 h-100">
                            <div class="table-card-header">
                                <h4 class="table-card-title"><i class="bi bi-pie-chart-fill text-success"></i><span>Tỷ lệ môn đạt / trượt</span></h4>
                            </div>
                            <div class="p-3 d-flex justify-content-center align-items-center" style="height:260px;">
                                <canvas id="studentPassChart"></canvas>
                            </div>
                        </div>
                    </div>
                </div>
            <?php endif; ?>
        </main>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
<?php if ($role === 'admin'): ?>
<script>
    new Chart(document.getElementById('adminRankChart'), {
        type: 'doughnut',
        data: {
            labels: <?= json_encode(array_keys($rankCounts), JSON_UNESCAPED_UNICODE) ?>,
            datasets: [{
                data: <?= json_encode(array_values($rankCounts)) ?>,
                backgroundColor: ['#10b981', '#3b82f6', '#f59e0b', '#94a3b8', '#ef4444'],
                borderWidth: 2,
                borderColor: '#ffffff'
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: { legend: { position: 'bottom' } }
        }
    });

    new Chart(document.getElementById('adminPassChart'), {
        type: 'bar',
        data: {
            labels: <?= json_encode(array_column($subjectStats, 'code'), JSON_UNESCAPED_UNICODE) ?>,
            datasets: [{
                label: 'Tỷ lệ đạt (%)',
                data: <?= json_encode(array_map('floatval', array_column($subjectStats, 'pass_rate'))) ?>,
                backgroundColor: '#7c3aed',
                borderRadius: 8,
                maxBarThickness: 42
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            scales: { y: { beginAtZero: true, max: 100 } },
            plugins: { legend: { display: false } }
        }
    });
</script>
<?php elseif ($role === 'student'): ?>
<script>
    new Chart(document.getElementById('studentSemChart'), {
        type: 'bar',
        data: {
            labels: <?= json_encode($semesterLabels ?? ['2025-1'], JSON_UNESCAPED_UNICODE) ?>,
            datasets: [{
                label: 'GPA học kỳ',
                data: <?= json_encode($semesterGpas ?? [0]) ?>,
                backgroundColor: '#7c3aed',
                borderRadius: 8,
                maxBarThickness: 48
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            scales: { y: { beginAtZero: true, max: 10 } },
            plugins: { legend: { display: false } }
        }
    });

    new Chart(document.getElementById('studentPassChart'), {
        type: 'doughnut',
        data: {
            labels: ['Đạt', 'Trượt'],
            datasets: [{
                data: [<?= (int)($passedCount ?? 0) ?>, <?= (int)($failedCount ?? 0) ?>],
                backgroundColor: ['#10b981', '#ef4444'],
                borderWidth: 2,
                borderColor: '#ffffff'
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: { legend: { position: 'bottom' } }
        }
    });
</script>
<?php endif; ?>
</body>
</html>
