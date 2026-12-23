<?php
define('APP_ROOT', dirname(__FILE__, 3));

// Bộ nạp biến môi trường từ file .env tại thư mục gốc (không lưu mật khẩu trong mã nguồn Git)
$envFile = APP_ROOT . '/.env';
if (is_file($envFile) && is_readable($envFile)) {
    $lines = file($envFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
    if ($lines !== false) {
        foreach ($lines as $line) {
            $line = trim($line);
            if ($line === '' || str_starts_with($line, '#') || !str_contains($line, '=')) {
                continue;
            }
            [$key, $val] = explode('=', $line, 2);
            $key = trim($key);
            $val = trim($val);
            if (strlen($val) >= 2 && (($val[0] === '"' && $val[-1] === '"') || ($val[0] === "'" && $val[-1] === "'"))) {
                $val = substr($val, 1, -1);
            }
            if ($key !== '' && getenv($key) === false) {
                putenv("{$key}={$val}");
                $_ENV[$key] = $val;
            }
        }
    }
}

if (!function_exists('envValue')) {
    function envValue($key, $default = '')
    {
        $v = getenv($key);
        if ($v === false || $v === '') {
            return $_ENV[$key] ?? $default;
        }
        return $v;
    }
}

define('DOMAIN', envValue('APP_DOMAIN', 'http://127.0.0.1:8000/'));
define('DB_HOST', envValue('DB_HOST', 'localhost'));
define('DB_NAME', envValue('DB_NAME', 'StudyHub_HQTCSDL'));

// 4 SQL Server Login riêng biệt theo vai trò — mật khẩu đọc hoàn toàn từ .env / biến môi trường
define('DB_ROLE_ACCOUNTS', [
    'admin'   => [
        'user' => envValue('DB_ADMIN_USER', 'studyhub_admin'),
        'pass' => envValue('DB_ADMIN_PASS', ''),
    ],
    'teacher' => [
        'user' => envValue('DB_TEACHER_USER', 'studyhub_teacher'),
        'pass' => envValue('DB_TEACHER_PASS', ''),
    ],
    'student' => [
        'user' => envValue('DB_STUDENT_USER', 'studyhub_student'),
        'pass' => envValue('DB_STUDENT_PASS', ''),
    ],
    'auth'    => [
        'user' => envValue('DB_AUTH_USER', 'studyhub_auth'),
        'pass' => envValue('DB_AUTH_PASS', ''),
    ],
]);
