<?php
// CLI only. Never run write tests against a working database.
if (PHP_SAPI !== 'cli' || !preg_match('/^StudyHub_Test_[a-f0-9]{32}$/D', $argv[2] ?? '')) exit(1);
putenv('DB_HOST=' . $argv[1]);
putenv('DB_NAME=' . $argv[2]);
require __DIR__ . '/../app/config/config.php';
require APP_ROOT . '/app/services/UserService.php';
require APP_ROOT . '/app/services/GradeService.php';
require APP_ROOT . '/app/services/ReportService.php';

function checkResult($ok, $message) {
    if (!$ok) throw new RuntimeException($message);
}
function expectDenied($code, callable $run) {
    try {
        $run();
    } catch (PDOException $e) {
        if ((int)$e->errorInfo[1] === $code) return;
        throw $e;
    }
    throw new RuntimeException("Expected SQL error $code.");
}

$auth = new UserService();
$cases = ['admin'=>'admin', 'gv.minh'=>'teacher', 'gv.hai'=>'teacher', 'an'=>'student', 'sv150'=>'student'];
foreach ($cases as $name => $role) {
    $email = $name . '@studyhub.edu.vn';
    $r = $auth->login($email, $role . '123');
    checkResult($r['success'], "Login $name failed");
    $uid = $r['user']->getId();
    $tid = $r['teacher_id'];
    $_SESSION = ['user_id'=>$uid, 'db_token'=>$r['db_token'], 'teacher_id'=>$tid, 'user_role'=>$role,
                'user_email'=>$email, 'user_name'=>$r['user']->getFullname(), 'student_id'=>$r['student_id']];
    $db = new DbConnection();
    $conn = $db->getConnection();
    checkResult($conn && $conn->query('SELECT DB_NAME()')->fetchColumn() === DB_NAME, $db->getLastError() ?: 'Wrong database');
    $g = new GradeService();
    $report = new ReportService();
    if ($role === 'student') {
        $portal = $g->getStudentPortalData($uid);
        checkResult($portal['profile']['user_id'] == $uid && $portal['transcript'], 'Own transcript');
        expectDenied(50015, fn() => $g->getStudentPortalData(5));
        expectDenied(50017, fn() => $conn->exec("EXEC dbo.sp_change_user_password 5, N'test'"));
        checkResult($auth->changePassword($uid, $email, 'student123', 'test-pass123')['success'], 'Change password');
        checkResult(!$auth->login($email, 'student123')['success'], 'Old password still accepted');
    } else {
        $rows = $g->getGradeDetails(null, null, $role, $tid);
        $expected = ['admin'=>912, 'gv.minh'=>119, 'gv.hai'=>120][$name];
        checkResult(count($rows) === $expected, "Unexpected number of grades for $name, got ".count($rows));
        foreach ([[0,''], [0,'2025-1'], [1,'2025-1'], [2,'2024-1']] as [$cid,$sem]) {
            $filtered = array_filter($rows, fn($row) => (!$cid || $row['class_id']==$cid) && (!$sem || $row['semester']===$sem));
            $stats = $report->getSubjectStatistics($role,$tid,$cid,$sem);
            $classes = $report->getClassReport($cid,$sem,$role,$tid);
            checkResult(array_sum(array_column($stats,'grade_count')) === count($filtered), 'Subject count mismatch');
            checkResult(array_sum(array_column($classes,'total_grade_entries')) === count($filtered), 'Class count mismatch');
            foreach ($stats as $stat) {
                $subset = array_filter($filtered, fn($row) => $row['subject_id']==$stat['id']);
                $scores = array_column($subset,'score');
                $rate = $scores ? round(100*count(array_filter($scores, fn($s) => $s>=4))/count($scores),2) : 0;
                checkResult($stat['pass_rate']==$rate && $stat['student_count']==count(array_unique(array_column($subset,'student_id'))), 'Subject stats mismatch');
            }
        }
        echo "$name: $expected grades, filtered reports OK\n";
        if ($role === 'teacher') {
            expectDenied(229, fn() => $conn->query('SELECT TOP 1 id FROM dbo.grades'));
            expectDenied(229, fn() => $conn->query('SELECT TOP 1 id FROM dbo.students'));
            expectDenied(50052, fn() => $g->upsertGrade(1,1,'2025-1',8,'admin',null));
            expectDenied(50052, fn() => $g->batchImportGrades(1,'2025-1','SV001:8',$email,'teacher',$tid+1));
            expectDenied(50017, fn() => $conn->exec("EXEC dbo.sp_change_user_password 5, N'test'"));
            if ($name === 'gv.minh') {
                expectDenied(50012, fn() => $g->upsertGrade(1,3,'2025-1',8,'teacher',$tid));
                $g->upsertGrade(1,1,'2025-1',8.75,'teacher',$tid);
                $g->batchImportGrades(1,'2025-1','SV001:8.25;SV002:7.5',$email,'teacher',$tid);
            }
        } else {
            $g->createSemester('2030-1','2030-01-01','2030-05-31');
            checkResult(in_array('2030-1',$g->getAvailableSemesters(true),true), 'New term missing');
        }
    }
    $auth->closeSession($r['db_token']);
    checkResult(!$conn->query('SELECT user_id FROM dbo.fn_session_user()')->fetchColumn(), 'Revoked token accepted');
    echo "$name: role and session OK\n";
}
