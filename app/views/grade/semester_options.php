<?php if (!$openSemesters): ?>
    <option value="">Chưa có học kỳ đang mở</option>
<?php endif; ?>
<?php foreach ($openSemesters as $code): ?>
    <option value="<?= htmlspecialchars($code) ?>" <?= ($semester ?? $selectedSemester ?? '') === $code ? 'selected' : '' ?>><?= htmlspecialchars($code) ?></option>
<?php endforeach; ?>
