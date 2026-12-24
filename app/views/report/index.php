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
    $totalClasses       = count($classReports);
    $totalStudentsCount = count($gpaRanking);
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
        <?php $headerTitle = $isAdmin ? 'Thống kê & Báo cáo' : 'Thống kê học tập'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <!-- PAGE BANNER -->
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2><?= $isAdmin ? 'Thống kê &amp; Báo cáo Đào tạo' : 'Thống kê Kết quả Học tập' ?></h2>
                    <p><?= $isAdmin ? 'Phân tích kết quả học tập, xếp hạng GPA và tỷ lệ đạt môn học trên toàn khoa.' : 'Phân tích kết quả học tập các lớp và môn học bạn được phân công phụ trách.' ?></p>
                </div>
                <span class="badge-code" style="font-size:13px; padding:7px 14px;">
                    <i class="bi bi-calendar3 me-1"></i>Học kỳ <?= htmlspecialchars($selectedSemester ?: 'Tất cả') ?>
                </span>
            </div>

            <!-- 4 KPI Cards -->
            <div class="kpi-grid">
                <div class="kpi-card">
                    <div>
                        <div class="kpi-label"><?= $isAdmin ? 'Lớp học phần' : 'Học phần phụ trách' ?></div>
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
                        <div class="kpi-label"><?= $isAdmin ? 'Môn học thống kê' : 'Môn có điểm' ?></div>
                        <div class="kpi-value"><?= $totalSubjectsCount ?></div>
                    </div>
                    <div class="kpi-icon amber"><i class="bi bi-journal-bookmark-fill"></i></div>
                </div>
            </div>

            <!-- 2 Charts -->
            <div class="row g-3 mb-3">
                <div class="col-lg-5">
                    <div class="table-card mb-0 h-100">
                        <div class="table-card-header">
                            <h4 class="table-card-title"><i class="bi bi-pie-chart-fill text-primary"></i><span>Phân bố xếp loại học lực</span></h4>
                        </div>
                        <div class="p-3 d-flex justify-content-center align-items-center" style="height:250px;">
                            <canvas id="reportRankChart"></canvas>
                        </div>
                    </div>
                </div>
                <div class="col-lg-7">
                    <div class="table-card mb-0 h-100">
                        <div class="table-card-header">
                            <h4 class="table-card-title"><i class="bi bi-bar-chart-fill text-success"></i><span>Điểm trung bình theo môn học</span></h4>
                        </div>
                        <div class="p-3" style="height:250px;">
                            <canvas id="reportAvgChart"></canvas>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Bao cao tong hop lop -->
            <div class="table-card">
                <div class="table-card-header">
                    <h4 class="table-card-title">
                        <i class="bi bi-bar-chart-fill text-primary"></i>
                        <span>Báo cáo tổng hợp theo lớp học phần &amp; Học kỳ</span>
                    </h4>
                </div>
                <div class="p-3 border-bottom bg-light-subtle">
                    <form method="GET" action="" class="row g-2 align-items-end">
                        <input type="hidden" name="controller" value="report">
                        <input type="hidden" name="action" value="index">
                        <div class="col-md-4 col-sm-6">
                            <label class="form-label small fw-semibold mb-1 text-secondary">Lớp học phần</label>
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
                            <select name="semester" class="form-select form-select-sm rounded-3" style="height:38px">
                                <option value="">Tất cả học kỳ</option>
                                <?php foreach ($semesters as $code): ?>
                                    <option value="<?= htmlspecialchars($code) ?>" <?= $selectedSemester === $code ? 'selected' : '' ?>><?= htmlspecialchars($code) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-5 d-flex gap-2">
                            <button type="submit" class="btn-purple-solid" style="height:38px;"><i class="bi bi-funnel-fill me-1"></i>Lọc báo cáo</button>
                            <?php if ($selectedClassId > 0 || $selectedSemester !== ''): ?>
                                <a href="?controller=report&action=index" class="btn btn-sm btn-outline-secondary d-inline-flex align-items-center" style="border-radius: 10px; height:38px;">Đặt lại</a>
                            <?php endif; ?>
                        </div>
                    </form>
                </div>
                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th>Lớp học phần</th>
                                <th>Môn học</th>
                                <th>Sĩ số</th>
                                <th class="text-center">Lượt điểm</th>
                                <th class="text-center">Điểm TB</th>
                                <th class="text-center">Giỏi (&ge;8)</th>
                                <th class="text-center">Đạt (&ge;4)</th>
                                <th class="text-center">Trượt (&lt;4)</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($classReports)): ?>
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
                            <?php else: ?>
                                <tr><td colspan="8" class="text-center text-muted py-4">Không có dữ liệu báo cáo phù hợp.</td></tr>
                            <?php endif; ?>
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
                                <span>GPA theo phạm vi đã chọn</span>
                            </h4>
                        </div>
                        <div class="table-responsive">
                            <table class="table-custom">
                                <thead>
                                    <tr>
                                        <th class="text-center">#</th>
                                        <th>Mã SV</th>
                                        <th>Họ và tên</th>
                                        <th>Lớp hành chính</th>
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
                                        <th class="text-center">Số SV</th>
                                        <th class="text-center">TB</th>
                                        <th>Đạt theo lượt</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <?php if (!$subjectStats): ?>
                                        <tr><td colspan="4" class="text-muted text-center">Chưa có điểm phù hợp với bộ lọc.</td></tr>
                                    <?php endif; ?>
                                    <?php foreach ($subjectStats as $st): ?>
                                        <tr>
                                            <td>
                                                <div class="fw-semibold"><?= htmlspecialchars($st['name']) ?></div>
                                                <small class="text-muted"><?= htmlspecialchars($st['code']) ?> • <?= (int)$st['credits'] ?> tín chỉ</small>
                                            </td>
                                            <td class="text-center"><?= (int)$st['student_count'] ?><small class="text-muted d-block"><?= (int)$st['grade_count'] ?> lượt</small></td>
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
        </main>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
<script>
    new Chart(document.getElementById('reportRankChart'), {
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

    new Chart(document.getElementById('reportAvgChart'), {
        type: 'bar',
        data: {
            labels: <?= json_encode(array_column($subjectStats, 'code'), JSON_UNESCAPED_UNICODE) ?>,
            datasets: [{
                label: 'Điểm trung bình',
                data: <?= json_encode(array_map('floatval', array_column($subjectStats, 'avg_score'))) ?>,
                backgroundColor: '#7c3aed',
                borderRadius: 8,
                maxBarThickness: 44
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            scales: { y: { beginAtZero: true, max: 10 } },
            plugins: { legend: { display: false } }
        }
    });
</script>
</body>
</html>
