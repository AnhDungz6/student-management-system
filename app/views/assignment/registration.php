<?php
$groups = [];
foreach ($catalog as $item) $groups[$item['semester']][] = $item;
?>
<nav class="mb-3"><a href="?controller=assignment">Xem lớp học phần của tôi</a></nav>
<?php if (!$groups): ?>
<div class="alert alert-light border">Chưa có lớp học phần nào đang nhận đăng ký.</div>
<?php endif ?>
<?php foreach ($groups as $term=>$rows):
    $credits=0;
    foreach ($rows as $s) if (in_array($s['state'],['joined','graded'],true)) $credits+=(int)$s['credits'];
?>
<section class="bg-white border rounded-4 p-3 mb-4">
  <div class="d-flex align-items-center justify-content-between flex-wrap gap-2 mb-3">
    <h5 class="mb-0">Học kỳ <?= $esc($term) ?></h5>
    <span class="badge rounded-pill text-bg-light border p-2">Đã đăng ký <?= $credits ?> tín chỉ</span>
  </div>
  <div class="table-responsive">
    <table class="table align-middle">
      <thead><tr><th>Lớp học phần</th><th>Môn học</th><th>Giảng viên</th><th>Tín chỉ</th><th>Sĩ số</th><th class="text-end">Đăng ký</th></tr></thead>
      <tbody>
      <?php foreach ($rows as $s):
          $joined=$s['state']==='joined';
          $reason=match ($s['state']) {
              'duplicate'=>'Đã học lớp khác cùng môn',
              'graded'=>'Đã có điểm',
              'available'=>$s['occupied'] >= $s['capacity']?'Hết chỗ':'',
              default=>''
          };
      ?>
        <tr class="<?= $joined?'table-light':'' ?>">
          <td><?= $esc($s['section_code']) ?></td>
          <td><?= $esc($s['subject_code'].' · '.$s['subject_name']) ?></td>
          <td><?= $esc($s['instructors'] ?? 'Chưa phân công') ?></td>
          <td><?= (int)$s['credits'] ?></td>
          <td><?= (int)$s['occupied'] ?>/<?= (int)$s['capacity'] ?></td>
          <td class="text-end text-nowrap">
            <?php if ($reason): ?><small class="text-secondary"><?= $esc($reason) ?></small>
            <?php else: ?>
              <form method="post" action="?controller=assignment&amp;action=<?= $joined?'cancel':'register' ?>"
                  data-code="<?= $esc($s['section_code']) ?>"
                  <?= $joined ? 'onsubmit="return confirm(\'Hủy đăng ký lớp \' + this.dataset.code + \'?\')"' : '' ?>>
                <input type="hidden" name="csrf" value="<?= $esc($token) ?>">
                <input type="hidden" name="section_id" value="<?= (int)$s['id'] ?>">
                <button class="btn btn-sm <?= $joined?'btn-outline-danger':'btn-primary' ?>"><?= $joined?'Hủy đăng ký':'Đăng ký' ?></button>
              </form>
            <?php endif ?>
          </td>
        </tr>
      <?php endforeach ?>
      </tbody>
    </table>
  </div>
</section>
<?php endforeach ?>
