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
    <?php $activeMenu = 'myGrades'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <?php $headerTitle = 'Bảng điểm cá nhân'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2>Bảng điểm cá nhân</h2>
                    <p>Tra cứu điểm từng môn học, điểm chữ, tín chỉ đạt và trạng thái chốt sổ theo từng học kỳ.</p>
                </div>
                <form method="GET" action="" class="d-flex align-items-center gap-2">
                    <input type="hidden" name="controller" value="report">
                    <input type="hidden" name="action" value="myGrades">
                    <select name="semester" class="form-select form-select-sm" style="border-radius:10px; height:38px; min-width:160px;" onchange="this.form.submit()">
                        <option value="">-- Tất cả học kỳ --</option>
                        <?php foreach ($semesters as $sem): ?>
                            <option value="<?= htmlspecialchars($sem) ?>" <?= ($selectedSemester === $sem) ? 'selected' : '' ?>>Học kỳ <?= htmlspecialchars($sem) ?></option>
                        <?php endforeach; ?>
                    </select>
                </form>
            </div>

            <?php if (!empty($flashError)): ?>
                <div class="alert alert-danger border-0 shadow-sm mb-3" style="border-radius: 12px;"><?= htmlspecialchars($flashError) ?></div>
            <?php endif; ?>

            <!-- 3 The tom tat theo hoc ky dang chon -->
            <div class="kpi-grid" style="grid-template-columns: repeat(3, minmax(0, 1fr));">
                <div class="kpi-card">
                    <div>
                        <div class="kpi-label"><?= $selectedSemester !== '' ? "GPA học kỳ {$selectedSemester}" : 'GPA tích lũy' ?></div>
                        <div class="kpi-value" style="color: #6d28d9;"><?= number_format($filteredGpa, 2) ?> <small class="fs-6 text-muted">/ 10</small></div>
                    </div>
                    <div class="kpi-icon purple"><i class="bi bi-award-fill"></i></div>
                </div>
                <div class="kpi-card">
                    <div>
                        <div class="kpi-label">Tổng tín chỉ đạt</div>
                        <div class="kpi-value"><?= (int)$passedCredits ?> <small class="fs-6 text-muted">/ <?= (int)$totalCredits ?> TC</small></div>
                    </div>
                    <div class="kpi-icon green"><i class="bi bi-journal-check"></i></div>
                </div>
                <div class="kpi-card">
                    <div>
                        <div class="kpi-label">Số môn học</div>
                        <div class="kpi-value"><?= count($transcript) ?> <small class="fs-6 text-muted">môn</small></div>
                    </div>
                    <div class="kpi-icon blue"><i class="bi bi-book-fill"></i></div>
                </div>
            </div>

            <!-- Bang diem chi tiet -->
            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-table text-primary"></i><span>Chi tiết điểm học tập</span></h4>
                    <span class="badge bg-light text-secondary border"><?= count($transcript) ?> môn học</span>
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
                                <th class="text-center">Trạng thái</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($transcript)): ?>
                                <?php foreach ($transcript as $row):
                                    $isLocked = (($row['status'] ?? 'open') === 'locked');
                                ?>
                                    <tr>
                                        <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($row['semester']) ?></span></td>
                                        <td><span class="badge-code"><?= htmlspecialchars($row['subject_code']) ?></span><br><span class="small text-secondary"><?= htmlspecialchars($row['section_code']) ?></span></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($row['subject_name']) ?></td>
                                        <td class="text-center"><?= (int)$row['credits'] ?></td>
                                        <td class="text-center fw-bold" style="color: #6d28d9;"><?= htmlspecialchars((string)$row['score']) ?></td>
                                        <td class="text-center"><span class="badge-rank rank-g"><?= htmlspecialchars($row['letter_grade']) ?></span></td>
                                        <td class="text-center">
                                            <span class="badge-rank <?= $row['result_label'] === 'Đạt' ? 'rank-xs' : 'rank-y' ?>">
                                                <?= htmlspecialchars($row['result_label']) ?>
                                            </span>
                                        </td>
                                        <td class="text-center">
                                            <?php if ($isLocked): ?>
                                                <span class="badge-rank rank-tb"><i class="bi bi-lock-fill me-1"></i>Đã chốt</span>
                                            <?php else: ?>
                                                <span class="badge-rank rank-k"><i class="bi bi-unlock-fill me-1"></i>Chưa chốt</span>
                                            <?php endif; ?>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="8" class="text-center text-muted py-4">Chưa có bản ghi điểm nào trong học kỳ này.</td></tr>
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
