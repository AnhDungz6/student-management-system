<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Quản lý điểm - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/grade.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<?php $isAdmin = (($_SESSION['user_role'] ?? '') === 'admin'); ?>
<div class="dashboard">
    <?php $activeMenu = 'grade'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <?php $headerTitle = 'Quản lý điểm'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
            <div class="page-banner">
                <div class="page-banner-title">
                    <h2><?= $isAdmin ? 'Quản lý điểm sinh viên' : 'Quản lý điểm các lớp phụ trách' ?></h2>
                    <p><?= $isAdmin ? 'Theo dõi, nhập điểm theo học kỳ, nhập điểm hàng loạt và chốt sổ điểm toàn khoa.' : 'Nhập điểm từng sinh viên hoặc nhập nhanh theo bảng cho các lớp và môn bạn phụ trách.' ?></p>
                </div>
                <div class="d-flex flex-wrap gap-2">
                    <button type="button" class="btn btn-sm btn-outline-primary fw-semibold px-3" style="border-radius:10px;" data-bs-toggle="modal" data-bs-target="#batchImportModal">
                        <i class="bi bi-table me-1"></i>Nhập điểm hàng loạt
                    </button>
                    <?php if ($isAdmin): ?>
                    <button type="button" class="btn btn-sm btn-outline-primary fw-semibold px-3 rounded-3" data-bs-toggle="modal" data-bs-target="#semesterModal">
                        <i class="bi bi-calendar3 me-1"></i>Học kỳ
                    </button>
                    <button type="button" class="btn btn-sm btn-outline-warning fw-semibold px-3" style="border-radius:10px;" data-bs-toggle="modal" data-bs-target="#lockSemesterModal">
                        <i class="bi bi-lock-fill me-1"></i>Khóa điểm học kỳ
                    </button>
                    <?php endif; ?>
                    <a href="?controller=addGrade" class="btn-purple-solid text-decoration-none">
                        <i class="bi bi-plus-circle-fill me-1"></i>Thêm điểm
                    </a>
                </div>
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

            <!-- Thanh Bo Loc: Hoc ky + Lop + Mon hoc + Trang thai + Tim kiem -->
            <div class="table-card mb-3">
                <div class="p-3">
                    <form method="GET" action="" class="row g-2 align-items-end">
                        <input type="hidden" name="controller" value="grade">
                        <input type="hidden" name="action" value="index">

                        <div class="col-md-2 col-sm-6">
                            <label class="form-label small fw-semibold text-secondary mb-1">Học kỳ</label>
                            <select name="semester" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="">-- Tất cả --</option>
                                <?php foreach ($semesters as $sem): ?>
                                    <option value="<?= htmlspecialchars($sem) ?>" <?= ($selectedSemester ?? '') === $sem ? 'selected' : '' ?>><?= htmlspecialchars($sem) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>

                        <div class="col-md-2 col-sm-6">
                            <label class="form-label small fw-semibold text-secondary mb-1">Lớp học phần</label>
                            <select name="class" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="">-- Tất cả --</option>
                                <?php foreach ($classes as $c): ?>
                                    <option value="<?= htmlspecialchars($c) ?>" <?= ($selectedClass ?? '') === $c ? 'selected' : '' ?>><?= htmlspecialchars($c) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>

                        <div class="col-md-3 col-sm-6">
                            <label class="form-label small fw-semibold text-secondary mb-1">Môn học</label>
                            <select name="subject_id" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="0">-- Tất cả môn học --</option>
                                <?php foreach ($subjects as $s): ?>
                                    <option value="<?= (int)$s->getId() ?>" <?= ($selectedSubject ?? 0) == $s->getId() ? 'selected' : '' ?>>
                                        <?= htmlspecialchars($s->getCode() . ' — ' . $s->getName()) ?>
                                    </option>
                                <?php endforeach; ?>
                            </select>
                        </div>

                        <div class="col-md-2 col-sm-6">
                            <label class="form-label small fw-semibold text-secondary mb-1">Trạng thái</label>
                            <select name="status" class="form-select form-select-sm" style="border-radius:10px; height:38px;">
                                <option value="">-- Tất cả --</option>
                                <option value="open" <?= ($selectedStatus ?? '') === 'open' ? 'selected' : '' ?>>Đang mở</option>
                                <option value="locked" <?= ($selectedStatus ?? '') === 'locked' ? 'selected' : '' ?>>Đã khóa</option>
                            </select>
                        </div>

                        <div class="col-md-3">
                            <label class="form-label small fw-semibold text-secondary mb-1">Tìm kiếm</label>
                            <div class="d-flex gap-1">
                                <input type="text" name="keyword" class="form-control form-control-sm" style="border-radius:10px; height:38px;"
                                       value="<?= htmlspecialchars($keyword ?? '') ?>" placeholder="Mã SV, họ tên...">
                                <button type="submit" class="btn-purple-solid px-3" style="height:38px;" title="Lọc"><i class="bi bi-search"></i></button>
                                <?php if (!empty($selectedClass) || !empty($selectedSubject) || !empty($selectedSemester) || !empty($selectedStatus) || !empty($keyword)): ?>
                                    <a href="?controller=grade&action=index" class="btn btn-sm btn-outline-secondary d-inline-flex align-items-center" style="border-radius:10px; height:38px;" title="Đặt lại"><i class="bi bi-arrow-counterclockwise"></i></a>
                                <?php endif; ?>
                            </div>
                        </div>
                    </form>
                </div>
            </div>

            <!-- Bang danh sach diem -->
            <div class="table-card mb-0">
                <div class="table-card-header">
                    <h4 class="table-card-title"><i class="bi bi-journal-check text-primary"></i><span>Danh sách điểm</span></h4>
                    <span class="badge bg-light text-secondary border"><?= count($gradeDetails) ?> bản ghi</span>
                </div>

                <div class="table-responsive">
                    <table class="table-custom">
                        <thead>
                            <tr>
                                <th>Mã SV</th>
                                <th>Họ và tên</th>
                                <th>Lớp học phần</th>
                                <th>Môn học</th>
                                <th class="text-center">Học kỳ</th>
                                <th class="text-center">Điểm</th>
                                <th class="text-center">Điểm chữ</th>
                                <th class="text-center">Trạng thái</th>
                                <th class="text-center">Thao tác</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (!empty($gradeDetails)): ?>
                                <?php foreach ($gradeDetails as $g):
                                    $isLocked = (($g['status'] ?? 'open') === 'locked');
                                ?>
                                    <tr>
                                        <td><span class="badge-code"><?= htmlspecialchars($g['student_code']) ?></span></td>
                                        <td class="fw-semibold"><?= htmlspecialchars($g['student_name']) ?></td>
                                        <td><?= htmlspecialchars($g['student_class'] ?? '') ?></td>
                                        <td>
                                            <span class="fw-semibold"><?= htmlspecialchars($g['subject_name']) ?></span>
                                            <small class="text-muted d-block"><?= htmlspecialchars($g['subject_code'] ?? '') ?></small>
                                        </td>
                                        <td class="text-center"><span class="badge bg-light text-dark border"><?= htmlspecialchars($g['semester']) ?></span></td>
                                        <td class="text-center fw-bold" style="color:#6d28d9;"><?= htmlspecialchars((string)$g['score']) ?></td>
                                        <td class="text-center"><span class="badge-rank rank-g"><?= htmlspecialchars($g['letter_grade']) ?></span></td>
                                        <td class="text-center">
                                            <?php if ($isLocked): ?>
                                                <span class="badge-rank rank-y"><i class="bi bi-lock-fill me-1"></i>Đã khóa</span>
                                            <?php else: ?>
                                                <span class="badge-rank rank-xs"><i class="bi bi-unlock-fill me-1"></i>Đang mở</span>
                                            <?php endif; ?>
                                        </td>
                                        <td class="text-center">
                                            <div class="d-inline-flex gap-2">
                                                <?php if (!$isLocked): ?>
                                                    <a href="?controller=editGrade&id=<?= (int)$g['id'] ?>" class="btn-action-edit" title="Chỉnh sửa điểm">
                                                        <i class="bi bi-pencil-square"></i>
                                                    </a>
                                                <?php else: ?>
                                                    <span class="btn btn-sm btn-light text-muted disabled" style="border-radius:10px;" title="Điểm đã khóa"><i class="bi bi-lock"></i></span>
                                                <?php endif; ?>
                                                <?php if ($isAdmin && !$isLocked): ?>
                                                    <a href="?controller=deleteGrade&id=<?= (int)$g['id'] ?>" class="btn-action-delete" title="Xóa điểm">
                                                        <i class="bi bi-trash3"></i>
                                                    </a>
                                                <?php endif; ?>
                                            </div>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php else: ?>
                                <tr><td colspan="9" class="text-center text-muted py-4">Không tìm thấy bản ghi điểm nào phù hợp.</td></tr>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </main>
    </div>
</div>

<!-- MODAL NHAP DIEM HANG LOAT DANG BANG -->
<div class="modal fade" id="batchImportModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow" style="border-radius:16px;">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-table text-primary me-2"></i>Nhập điểm hàng loạt theo lớp</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST" action="?controller=grade&action=batchImport">
                <div class="modal-body">
                    <div class="row g-2 mb-3">
                        <div class="col-md-4">
                            <label class="form-label small fw-semibold">Lớp học phần</label>
                            <select id="batchClassSelect" name="section_code" class="form-select form-select-sm" style="border-radius:10px; height:38px;" required>
                                <?php foreach ($classes as $c): ?>
                                    <option value="<?= htmlspecialchars($c) ?>" <?= ($selectedClass === $c) ? 'selected' : '' ?>><?= htmlspecialchars($c) ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-5">
                            <label class="form-label small fw-semibold">Môn học</label>
                            <select name="subject_id" class="form-select form-select-sm" style="border-radius:10px; height:38px;" required>
                                <?php foreach ($subjects as $sub): ?>
                                    <option value="<?= (int)$sub->getId() ?>" <?= ($selectedSubject == $sub->getId()) ? 'selected' : '' ?>>
                                        <?= htmlspecialchars($sub->getCode() . ' — ' . $sub->getName()) ?>
                                    </option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="col-md-3">
                            <label class="form-label small fw-semibold">Học kỳ</label>
                            <select name="semester" class="form-select" required>
                                <?php include APP_ROOT . '/app/views/grade/semester_options.php'; ?>
                            </select>
                        </div>
                    </div>

                    <div class="table-responsive border rounded-3" style="max-height:320px; overflow-y:auto;">
                        <table class="table table-sm table-hover align-middle mb-0">
                            <thead class="table-light sticky-top">
                                <tr>
                                    <th style="width:130px;">Mã SV</th>
                                    <th>Họ và tên</th>
                                    <th style="width:160px;">Điểm (0 – 10)</th>
                                </tr>
                            </thead>
                            <tbody id="batchStudentTableBody"></tbody>
                        </table>
                    </div>
                    <small class="text-muted d-block mt-2">
                        <i class="bi bi-info-circle me-1"></i>Để trống ô điểm nếu chưa muốn cập nhật sinh viên đó. Nếu có bất kỳ điểm nào ngoài khoảng 0–10 hoặc không hợp lệ, toàn bộ lượt nhập sẽ được hủy an toàn.
                    </small>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-light" style="border-radius:10px;" data-bs-dismiss="modal">Hủy</button>
                    <button type="submit" class="btn-purple-solid"><i class="bi bi-save2 me-1"></i>Lưu toàn bộ bảng điểm</button>
                </div>
            </form>
        </div>
    </div>
</div>

<?php if ($isAdmin): ?>
<!-- MODAL KHOA DIEM HOC KY -->
<div class="modal fade" id="semesterModal" tabindex="-1" aria-labelledby="semesterTitle" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered modal-dialog-scrollable">
        <form class="modal-content rounded-4" method="post" action="?controller=grade&action=createSemester">
            <div class="modal-header">
                <h5 class="modal-title fw-bold" id="semesterTitle">Quản lý học kỳ</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Đóng"></button>
            </div>
            <div class="modal-body">
                <?php foreach ($semesters as $term): ?>
                    <div class="d-flex justify-content-between border-bottom py-2">
                        <?php [$year, $number] = explode('-', $term); ?>
                        <span><?= $number === '3' ? 'Học kỳ hè' : 'Học kỳ ' . (int)$number ?> · <?= (int)$year ?>–<?= (int)$year + 1 ?></span>
                        <?php if (in_array($term, $openSemesters, true)): ?>
                            <span class="text-success">Đang mở</span>
                        <?php else: ?>
                            <span class="text-muted"><i class="bi bi-lock"></i> Đã khóa</span>
                        <?php endif; ?>
                    </div>
                <?php endforeach; ?>
                <div class="row g-2 mt-3">
                    <label class="col">Năm bắt đầu
                        <input class="form-control" type="number" min="1000" max="9998" name="academic_year" placeholder="Ví dụ 2025" required>
                    </label>
                    <label class="col">Học kỳ
                        <select class="form-select" name="term_no" required>
                            <option value="1">Học kỳ 1</option>
                            <option value="2">Học kỳ 2</option>
                            <option value="3">Học kỳ hè</option>
                        </select>
                    </label>
                </div>
                <small class="text-secondary">Ví dụ, nhập 2025 cho năm học 2025–2026.</small>
                <div class="row g-2 mt-1">
                    <label class="col">Bắt đầu<input type="date" name="start_date" class="form-control"></label>
                    <label class="col">Kết thúc<input type="date" name="end_date" class="form-control"></label>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-light" data-bs-dismiss="modal">Hủy</button>
                <button type="submit" class="btn-purple-solid">Tạo học kỳ</button>
            </div>
        </form>
    </div>
</div>
<div class="modal fade" id="lockSemesterModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow" style="border-radius:16px;">
            <div class="modal-header border-bottom">
                <h5 class="modal-title fw-bold"><i class="bi bi-lock-fill text-warning me-2"></i>Chốt &amp; Khóa điểm học kỳ</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST" action="?controller=grade&action=lockSemester">
                <div class="modal-body">
                    <p class="small text-muted">Sau khi chốt sổ điểm, toàn bộ bản ghi điểm thuộc học kỳ được chọn sẽ chuyển sang trạng thái <strong>Đã khóa</strong> và không thể thêm, sửa hoặc xóa điểm.</p>
                    <label class="form-label small fw-semibold">Chọn học kỳ cần chốt</label>
                    <select name="semester" class="form-select" required>
                                <?php include APP_ROOT . '/app/views/grade/semester_options.php'; ?>
                            </select>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-light" style="border-radius:10px;" data-bs-dismiss="modal">Hủy</button>
                    <button type="submit" class="btn btn-warning fw-semibold" style="border-radius:10px;" onclick="return confirm('Xác nhận khóa toàn bộ điểm học kỳ này?')">Xác nhận khóa</button>
                </div>
            </form>
        </div>
    </div>
</div>
<?php endif; ?>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script>
    const studentsByClass = <?= json_encode($studentsByClass, JSON_HEX_TAG) ?>;
    const assignments = <?= json_encode($batchAssignments, JSON_HEX_TAG) ?>;
    const modal = document.getElementById('batchImportModal');
    const batchClass = modal.querySelector('#batchClassSelect');
    const batchSubject = modal.querySelector('[name="subject_id"]');
    const batchTerm = modal.querySelector('[name="semester"]');
    const batchBody = modal.querySelector('#batchStudentTableBody');

    function filterOptions(select, allowed) {
        for (const option of select.options) {
            option.hidden = option.disabled = !allowed(option.value);
        }
        if (!select.selectedOptions.length || select.selectedOptions[0].disabled) {
            select.selectedIndex = Array.from(select.options).findIndex(option => !option.disabled);
        }
    }

    function renderBatchStudents() {
        if (assignments !== null) {
            const classes = assignments[batchTerm.value] || {};
            filterOptions(batchClass, code => Object.hasOwn(classes, code));
            const subjects = classes[batchClass.value] || [];
            filterOptions(batchSubject, id => subjects.includes(Number(id)));
        }
        const list = studentsByClass[batchClass.value] || [];
        batchBody.replaceChildren();
        if (!list.length || !batchTerm.value || !batchSubject.value) {
            const cell = batchBody.insertRow().insertCell();
            cell.colSpan = 3;
            cell.className = 'text-center text-muted py-3';
            cell.textContent = 'Chưa có lớp, môn hoặc sinh viên phù hợp trong học kỳ này.';
            return;
        }
        for (const student of list) {
            const row = batchBody.insertRow();
            const badge = document.createElement('span');
            badge.className = 'badge-code';
            badge.textContent = student.code;
            row.insertCell().append(badge);
            row.insertCell().textContent = student.name;
            const input = document.createElement('input');
            Object.assign(input, {type:'number', min:'0', max:'10', step:'0.01',
                name:'scores[' + student.code + ']', placeholder:'Nhập điểm',
                className:'form-control form-control-sm rounded-3'});
            row.insertCell().append(input);
        }
    }

    batchClass.addEventListener('change', renderBatchStudents);
    batchTerm.addEventListener('change', renderBatchStudents);
    renderBatchStudents();
</script>
</body>
</html>
