<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Chỉnh sửa điểm - StudyHub</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <!-- CSS Quan ly Diem -->
    <link rel="stylesheet" href="asset/css/grade.css">
</head>

<body>
    <div class="dashboard">
        <?php $activeMenu = 'grade'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

        <div class="main-area">
        <?php $headerTitle = 'Quản lý điểm • Chỉnh sửa'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

            <main class="content">
                <div class="mb-3">
                    <a href="?controller=grade&action=index" class="btn btn-sm btn-outline-secondary" style="border-radius: 8px;">
                        <i class="bi bi-arrow-left me-1"></i> Quay lại danh sách điểm
                    </a>
                </div>

                <div class="form-card">
                    <div class="form-card-header">
                        <div class="edit-icon-box"><i class="bi bi-pencil-square"></i></div>
                        <h3 class="form-title">Cập nhật điểm</h3>
                        <p class="form-subtitle">Chỉnh sửa thông tin sinh viên, môn học hoặc điểm số</p>
                        <span class="grade-badge-id"><i class="bi bi-hash"></i> ID điểm: <?= htmlspecialchars((string)$grade->getId()) ?></span>
                    </div>

                    <?php if (!empty($errorMessage)): ?>
                        <div class="alert alert-danger" role="alert"><?= htmlspecialchars($errorMessage); ?></div>
                    <?php endif; ?>

                    <form action="?controller=editGrade&id=<?= urlencode((string)$grade->getId()) ?>" method="POST">
                        <div class="form-group-custom">
                            <label for="student_code" class="form-label-custom">Mã sinh viên <span class="text-danger">*</span></label>
                            <div class="input-wrapper">
                                <span class="input-icon"><i class="bi bi-person-vcard"></i></span>
                                <input type="text" class="form-input-custom" id="student_code" name="student_code" readonly
                                    value="<?= htmlspecialchars($studentCode ?? (string)$grade->getStudentCode()) ?>" required>
                            </div>
                        </div>

                        <div class="form-group-custom">
                            <label for="subject_code" class="form-label-custom">Mã môn học <span class="text-danger">*</span></label>
                            <div class="input-wrapper">
                                <span class="input-icon"><i class="bi bi-book"></i></span>
                                <input type="text" class="form-input-custom" id="subject_code" name="subject_code" readonly
                                    value="<?= htmlspecialchars($subjectCode ?? (string)($grade->getSubjectCode() ?? '')) ?>"
                                    placeholder="Nhập mã môn học đã tồn tại" required>
                            </div>
                        </div>

                        <div class="form-group-custom">
                            <label for="semester" class="form-label-custom">Học kỳ <span class="text-danger">*</span></label>
                            <div class="input-wrapper">
                                <span class="input-icon"><i class="bi bi-calendar3"></i></span>
                                <input type="text" class="form-input-custom" id="semester" name="semester" readonly
                                    value="<?= htmlspecialchars($semester ?? (string)$grade->getSemester()) ?>"
                                    placeholder="Ví dụ: 2025-1" required>
                            </div>
                        </div>

                        <div class="form-group-custom">
                            <label for="score" class="form-label-custom">Điểm <span class="text-danger">*</span></label>
                            <div class="input-wrapper">
                                <span class="input-icon"><i class="bi bi-award"></i></span>
                                <input type="number" class="form-input-custom" id="score" name="score"
                                    min="0" max="10" step="0.01" value="<?= htmlspecialchars((string)($scoreInput ?? $grade->getScore())) ?>" required>
                            </div>
                        </div>

                        <div class="d-flex justify-content-end gap-2 mt-4 pt-2">
                            <a href="?controller=grade&action=index" class="btn-cancel-custom">
                                <i class="bi bi-x-circle"></i><span>Hủy bỏ</span>
                            </a>
                            <button type="submit" name="btn_update" class="btn-submit-blue">
                                <i class="bi bi-save2"></i><span>Cập nhật thay đổi</span>
                            </button>
                        </div>
                    </form>
                </div>
            </main>
        </div>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>
