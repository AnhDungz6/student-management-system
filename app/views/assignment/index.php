<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= $register ? 'Đăng ký học phần' : 'Lớp học phần' ?> - StudyHub</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="asset/css/style.css">
    <link rel="stylesheet" href="asset/css/report.css">
</head>

<body>
<div class="dashboard">
    <?php $activeMenu = $register ? 'registration' : 'assignment'; include APP_ROOT . '/app/views/layouts/sidebar.php'; ?>

    <div class="main-area">
        <?php $headerTitle = $register ? 'Đăng ký học phần' : 'Lớp học phần'; include APP_ROOT . '/app/views/layouts/header.php'; ?>

        <main class="content">
<?php
$esc = static fn($value) => htmlspecialchars((string)$value, ENT_QUOTES, 'UTF-8');
$fields = '<input type="hidden" name="csrf" value="'.$token.'"><input type="hidden" name="section_id" value="'.$id.'">';
$gradeLink = static fn($s) => '?controller=grade&amp;'.http_build_query([
    'class'=>$s['section_code'],'subject_id'=>$s['subject_id'],'semester'=>$s['semester']
], '', '&amp;');
?>
<div class="page-banner">
  <div class="page-banner-title">
    <h2><?= $current ? $esc($current['section_code'].' · '.$current['subject_name']) : $esc($headerTitle) ?></h2>
    <p>Khoa Công nghệ thông tin · <?= $current ? 'Học kỳ '.$esc($current['semester']).' · '.$current['current_students'].'/'.$current['capacity'].' sinh viên' :
        match ($role) {
            'admin'=>'Mở lớp, phân công giảng dạy và xếp sinh viên từ các lớp hành chính.',
            'teacher'=>'Các lớp bạn được phân công giảng dạy.',
            default=>$register ? 'Chọn một lớp cho mỗi môn trong kỳ. Chỉ hủy được khi chưa có điểm.' : 'Danh sách các lớp bạn tham gia theo học kỳ.'
        } ?></p>
  </div>
  <?php if ($current): ?><a class="btn btn-outline-secondary" href="?controller=assignment">Tất cả lớp học phần</a><?php endif ?>
</div>
<?php if ($flashError): ?><div class="alert alert-danger"><?= $esc($flashError) ?></div><?php endif ?>
<?php if ($flashSuccess): ?><div class="alert alert-success"><?= $esc($flashSuccess) ?></div><?php endif ?>
<?php if ($register): ?>
  <?php include __DIR__.'/registration.php'; ?>
<?php elseif (!$current): ?>
  <?php if ($admin && $windows): ?>
    <section class="bg-white border rounded-4 p-3 mb-3">
      <h5>Đợt đăng ký</h5>
      <?php foreach ($windows as $w): $open=(bool)$w['registration_open']; ?>
        <form method="post" action="?controller=assignment&amp;action=window" class="d-flex gap-3 align-items-center flex-wrap py-2">
          <?= $fields ?>
          <input type="hidden" name="term" value="<?= (int)$w['id'] ?>">
          <strong><?= $esc($w['semester_code']) ?></strong>
          <span class="<?= $open?'text-success':'text-muted' ?>"><?= $open?'Đang nhận đăng ký':'Đã đóng đăng ký' ?></span>
          <button name="enabled" value="<?= $open?0:1 ?>" class="btn btn-sm ms-auto <?= $open?'btn-outline-danger':'btn-outline-primary' ?>"><?= $open?'Đóng đăng ký':'Mở đăng ký' ?></button>
        </form>
      <?php endforeach ?>
    </section>
  <?php elseif ($role==='student'): ?>
    <a class="btn-purple-solid d-inline-block mb-3" href="?controller=assignment&amp;action=registration">Đăng ký hoặc hủy học phần</a>
  <?php endif ?>
  <?php if ($admin): ?>
    <details class="bg-white border rounded-4 p-3 mb-3">
      <summary class="fw-semibold">Mở lớp học phần</summary>
      <?php if (!$terms): ?><p class="mt-2">Hãy tạo học kỳ trong mục Quản lý điểm trước khi mở lớp.</p>
      <?php else: ?>
      <form method="post" action="?controller=assignment&amp;action=create" class="row g-2 mt-2 align-items-end">
        <?= $fields ?>
        <label class="col-md-3">Mã lớp học phần<input required class="form-control" name="code" maxlength="60" placeholder="HQTCSDL-01-2026"></label>
        <label class="col-md-4">Môn học<select class="form-select" required name="subject_id">
          <?php foreach ($subjects as $m): ?><option value="<?= (int)$m->getId() ?>"><?= $esc($m->getCode().' · '.$m->getName()) ?></option><?php endforeach ?>
        </select></label>
        <label class="col-md-2">Học kỳ<select class="form-select" required name="semester"><?php foreach ($terms as $term): ?><option><?= $esc($term) ?></option><?php endforeach ?></select></label>
        <label class="col-md-1">Sĩ số<input type="number" class="form-control" min="1" required name="capacity" value="40"></label>
        <div class="col-md-2"><button class="btn-purple-solid">Mở lớp</button></div>
      </form>
      <?php endif ?>
    </details>
  <?php endif ?>
  <div class="bg-white border rounded-4 p-3">
    <div class="d-flex gap-3 align-items-center mb-3 flex-wrap">
      <h5 class="mb-0">Danh sách học phần (<?= count($sections) ?>)</h5>
      <input type="search" class="form-control ms-auto" style="max-width:340px" id="sectionSearch" aria-label="Tìm lớp học phần" placeholder="Tìm theo mã lớp, tên môn, học kỳ…">
    </div>
    <div class="table-responsive">
    <table class="table align-middle mb-0"><thead><tr><th>Học kỳ</th><th>Lớp học phần</th><th>Môn học</th>
      <?php if ($admin): ?><th>Giảng viên</th><?php endif ?><th>Sĩ số</th><th>Trạng thái</th><th></th></tr></thead>
      <tbody id="sectionRows">
      <?php foreach ($sections as $s): ?>
        <tr><td><?= $esc($s['semester']) ?></td><td><span class="badge-code"><?= $esc($s['section_code']) ?></span></td>
        <td><?= $esc($s['subject_code'].' · '.$s['subject_name']) ?></td>
        <?php if ($admin): ?><td><?= $esc(implode(', ',array_column($staff[$s['id']] ?? [],'teacher_name')) ?: 'Chưa phân công') ?></td><?php endif ?>
        <td><?= $s['current_students'].'/'.$s['capacity'] ?></td><td><?= $s['status']==='open'?'Đang mở':'Đã khóa' ?></td>
        <td class="text-end"><?php if ($role==='student'): ?>
          <a href="?controller=report&amp;action=myGrades&amp;semester=<?= urlencode($s['semester']) ?>">Bảng điểm kỳ</a>
        <?php else: ?><a class="btn btn-outline-primary btn-sm" href="?controller=assignment&amp;section=<?= (int)$s['id'] ?>"><?= $admin?'Quản lý':'Xem lớp' ?></a><?php endif ?></td></tr>
      <?php endforeach ?>
      </tbody>
    </table>
    <p id="noResults" class="text-center text-secondary p-3" <?= $sections?'hidden':'' ?>>Chưa có lớp học phần phù hợp.</p>
    </div>
  </div>
  <script>
    document.getElementById('sectionSearch').addEventListener('input', function () {
      let found = false;
      for (const row of document.querySelectorAll('#sectionRows tr')) {
        row.hidden = !row.textContent.toLowerCase().includes(this.value.trim().toLowerCase());
        if (!row.hidden) found = true;
      }
      document.getElementById('noResults').hidden = found;
    });
  </script>
<?php elseif ($role !== 'student'): ?>
  <?php if ($admin): ?>
  <div class="bg-white rounded-4 border p-3 mb-3">
    <h5>Phân công giảng dạy</h5>
    <?php foreach ($staff[$id] ?? [] as $t): ?>
    <form method="post" class="mb-2" action="?controller=assignment&amp;action=delete">
      <?= $fields.$esc($t['teacher_code'].' · '.$t['teacher_name']) ?>
      <?php if ($canEdit): ?><button class="btn btn-sm btn-outline-danger ms-2" name="assignment_id" value="<?= (int)$t['id'] ?>" onclick="return confirm('Hủy phân công và thu hồi quyền truy cập lớp này?')">Hủy phân công</button><?php endif ?>
    </form>
    <?php endforeach ?>
    <?php if (empty($staff[$id])): ?><p class="text-secondary">Chưa phân công giảng viên.</p><?php endif ?>
    <?php if ($canEdit): ?>
    <form method="post" class="d-flex gap-2" action="?controller=assignment&amp;action=store">
      <?= $fields ?><select name="teacher_id" class="form-select w-50" aria-label="Giảng viên" required>
      <option value="">Chọn giảng viên</option>
      <?php foreach ($teachers as $t): ?><option value="<?= (int)$t['id'] ?>"><?= $esc($t['teacher_code'].' · '.$t['full_name']) ?></option><?php endforeach ?>
      </select><button class="btn-purple-solid">Phân công</button>
    </form>
    <?php endif ?>
  </div>
  <?php endif ?>
  <div class="bg-white border rounded-4 p-3">
    <div class="d-flex justify-content-between align-items-center mb-3">
      <h5>Danh sách sinh viên</h5><a class="btn btn-outline-primary" href="<?= $gradeLink($current) ?>">Mở bảng điểm</a>
    </div>
    <?php if ($canEdit && $students): ?>
    <form method="post" class="d-flex gap-2 mb-3" action="?controller=assignment&amp;action=enroll">
      <?= $fields ?><select class="form-select w-50" name="student_id" aria-label="Sinh viên" required>
        <option value="">Chọn sinh viên từ lớp hành chính</option>
        <?php foreach ($students as $sv): ?><option value="<?= (int)$sv['id'] ?>"><?= $esc($sv['student_code'].' · '.$sv['full_name'].' · '.$sv['class_code']) ?></option><?php endforeach ?>
      </select><button class="btn-purple-solid">Thêm vào lớp</button>
    </form>
    <?php elseif ($current['status']!=='open'): ?><p class="text-secondary">Học kỳ đã khóa. Chỉ được xem dữ liệu.</p>
    <?php elseif ($admin && $current['current_students'] >= $current['capacity']): ?><p>Lớp đã đủ sĩ số.</p>
    <?php elseif ($admin): ?><p class="text-secondary">Tất cả sinh viên đã được xếp lớp cho môn này trong học kỳ hiện tại.</p><?php endif ?>
    <div class="table-responsive"><table class="table align-middle"><thead><tr><th>Mã sinh viên</th><th>Họ tên</th><th>Lớp hành chính</th><th>Điểm</th><th></th></tr></thead><tbody>
    <?php foreach ($roster as $sv): ?>
      <tr><td><?= $esc($sv['student_code']) ?></td><td><?= $esc($sv['full_name']) ?></td><td><?= $esc($sv['class_code']) ?></td><td><?= $sv['grade_id']?'Đã nhập':'Chưa nhập' ?></td>
      <td><?php if ($canEdit && !$sv['grade_id']): ?><form method="post" action="?controller=assignment&amp;action=withdraw"><?= $fields ?>
        <button class="btn btn-sm btn-outline-danger" name="student_id" value="<?= (int)$sv['student_id'] ?>" onclick="return confirm('Rút sinh viên khỏi lớp học phần này?')">Rút khỏi lớp</button>
      </form><?php endif ?></td></tr>
    <?php endforeach ?>
    </tbody></table></div>
    <?php if (!$roster): ?><p class="text-center text-secondary">Chưa có sinh viên trong lớp học phần.</p><?php endif ?>
  </div>
<?php endif ?>
</main></div></div></body></html>
