<?php
define('APP_ROOT', dirname(__FILE__, 3)); // Duong dan goc toi thu muc du an
define('DOMAIN', 'http://localhost/studyhub-hqtcsdl/public/');

// Cau hinh ket noi CSDL mac dinh (fallback)
define('DB_HOST', 'localhost');
define('DB_USER', 'root');
define('DB_PASS', '');
define('DB_NAME', 'studyhub_hqtcsdl');

// Cau hinh tai khoan MySQL/MariaDB theo tung vai tro (RBAC tang HQTCSDL)
define('DB_ROLE_ACCOUNTS', [
    'admin'   => ['user' => 'db_admin',   'pass' => 'Admin@123'],
    'teacher' => ['user' => 'db_teacher', 'pass' => 'Teacher@123'],
    'student' => ['user' => 'db_student', 'pass' => 'Student@123'],
]);
