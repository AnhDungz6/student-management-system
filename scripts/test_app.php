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

require_once APP_ROOT . '/app/services/SectionService.php';
require_once APP_ROOT . '/app/services/StudentService.php';
require_once APP_ROOT . '/app/services/SubjectService.php';
set_error_handler(static function($level,$message,$file,$line) {
    if (error_reporting() & $level) throw new ErrorException($message,0,$level,$file,$line);
});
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
            $filtered = array_filter($rows, fn($row) => (!$cid || $row['section_id']==$cid) && (!$sem || $row['semester']===$sem));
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
    $_SERVER['REQUEST_METHOD']='GET';
    $pages=['Assignment','Home','Profile'];
    if ($role!=='student') $pages=array_merge($pages,['Grade','Student','Subject','Report']);
    $sectionService=new SectionService();
    $list=$sectionService->all();
    checkResult($list, 'Missing sections');
    if ($role==='student') {
        expectDenied(229, fn()=>$conn->query('SELECT * FROM dbo.enrollments'));
        expectDenied(229, fn()=>$conn->query('SELECT * FROM dbo.v_roster'));
        $knownSections = array_column($list,'id');
        foreach ($portal['transcript'] as $row) {
            checkResult(in_array($row['section_id'],$knownSections), 'Transcript outside enrollment');
        }
    }
    foreach ($pages as $pageName) {
        require_once APP_ROOT."/app/controllers/{$pageName}Controller.php";
        $controllerClass=$pageName.'Controller';
        $_GET=[];
        ob_start();
        (new $controllerClass())->index();
        if ($pageName==='Assignment') {
            $_GET=['section'=>$list[0]['id']];
            (new $controllerClass())->index();
        }
        if ($pageName==='Grade') (new $controllerClass())->add();
        if ($role==='student' && $pageName==='Home') {
            require_once APP_ROOT.'/app/controllers/ReportController.php';
            (new ReportController())->myGrades();
        }
        checkResult(strlen(ob_get_clean())>200,"Empty page $pageName");
    }
    $_GET=[];
    $name=strstr($email,'@',true);
    $auth->closeSession($r['db_token']);
    checkResult(!$conn->query('SELECT user_id FROM dbo.fn_session_user()')->fetchColumn(), 'Revoked token accepted');
    echo "$name: role and session OK\n";
}

// Cùng môn, cùng học kỳ, hai lớp độc lập; lớp thứ nhất có sinh viên từ hai lớp hành chính.
function actorSession($auth,$name,$role,$password=null) {
    $email = $name.'@studyhub.edu.vn';
    $r = $auth->login($email,$password ?? $role.'123');
    checkResult($r['success'], "Unable to sign in $name");
    return ['user_id'=>$r['user']->getId(), 'db_token'=>$r['db_token'], 'teacher_id'=>$r['teacher_id'],
            'user_role'=>$role, 'user_email'=>$email, 'user_name'=>$r['user']->getFullname(), 'student_id'=>$r['student_id']];
}
$office = actorSession($auth,'admin','admin');
$minh = actorSession($auth,'gv.minh','teacher');
$hai = actorSession($auth,'gv.hai','teacher');
$_SESSION = $office;
$sections = new SectionService();
$reports = new ReportService();
$subjects = new SubjectService();
$a = $sections->create('TEST-A',2,'2030-1',2);
$b = $sections->create('TEST-B',2,'2030-1',5);
$subjects->assignTeacherSubject($minh['teacher_id'],2,$a,'2030-1');
$subjects->assignTeacherSubject($hai['teacher_id'],2,$b,'2030-1');
$sections->changeRoster($a,1,false);
$other = (new DbConnection())->getConnection()->query('SELECT TOP 1 id FROM dbo.students WHERE class_id=2 ORDER BY id')->fetchColumn();
$sections->changeRoster($a,$other,false);
expectDenied(50064,fn()=>$sections->changeRoster($a,2,false));
expectDenied(50063,fn()=>$sections->changeRoster($b,1,false));
$sections->changeRoster($b,2,false);
$eligible = fn() => array_map('intval',array_column($sections->eligibleStudents($b),'id'));
$candidates = $eligible();
checkResult($candidates && !in_array(1,$candidates,true) && !in_array(2,$candidates,true),
    'Dropdown must exclude this section and parallel sections');
checkResult(!$sections->eligibleStudents($a), 'Full section has candidates');
$sections->changeRoster($b,2,true);
checkResult(in_array(2,$eligible(),true), 'Withdrawn student cannot rejoin');
echo "PASS enrollment dropdown - same subject and semester, withdrawal and full capacity\n";
$sections->changeRoster($b,2,false);
$studentSession = actorSession($auth,'an','student','test-pass123');
$_SESSION=$studentSession;
$ownClasses = new SectionService();
checkResult($ownClasses->find($a) && !$ownClasses->find($b),'Student sees only enrolled section');
$auth->closeSession($studentSession['db_token']);

$_SESSION = $minh;
$g = new GradeService();
$mine = new SectionService();
$tid = $minh['teacher_id'];
checkResult(count($mine->roster($a))===2 && !$mine->roster($b) && !$mine->find($b),'Roster isolation');
checkResult(count((new StudentService())->searchStudents('', $a,'teacher',$tid))===2, 'Teacher search');
$g->upsertGrade(1,2,'2030-1',7,'teacher',$tid,$a);
$g->upsertGrade($other,2,'2030-1',8,'teacher',$tid,$a);
expectDenied(50012,fn()=>$g->upsertGrade(2,2,'2030-1',7,'teacher',$tid,$b));
expectDenied(50012,fn()=>$g->upsertGrade(1,2,'2030-1',7,'teacher',$tid,$b));
expectDenied(50012,fn()=>$g->batchImportGrades(2,'2030-1','SV001:4;SV002:9',$minh['user_email'],'teacher',$tid,$a));
$verify = function () use ($tid,$g,$a) {
    $grades = $g->getGradeDetails('TEST-A',2,'teacher',$tid);
    checkResult(count($grades)===2 && (float)$grades[0]['score']===7.0,'Batch or transfer affected grades');
    checkResult(count((new ReportService())->getGpaRanking($a,'teacher',$tid,'2030-1'))===2,'Ranking');
};
$verify();
$_SESSION=$office;
expectDenied(50061,fn()=>$sections->changeRoster($a,1,true));
$adminConn=(new DbConnection())->getConnection();
$adminConn->exec("EXEC dbo.sp_tx_transfer_student_class 1,2,'test'");
$_SESSION=$minh;
$verify();
$_SESSION=$hai;
checkResult(!(new SectionService())->find($a),'Other instructor sees section');
checkResult(!(new GradeService())->getGradeDetails('TEST-A',2,'teacher',$hai['teacher_id']),'Other instructor sees grades');
$_SESSION=$office;
$assignment = array_values(array_filter($reports->getTeachingAssignments(),fn($r)=>$r['section_id']==$a))[0];
$reports->deleteAssignment($assignment['id'],$a);
$_SESSION=$minh;
checkResult(!$mine->find($a) && !$mine->roster($a),'Stale assignment still visible');
expectDenied(50012,fn()=>$g->upsertGrade(1,2,'2030-1',5,'teacher',$tid,$a));
$_SESSION=$office;
$adminConn->exec("EXEC dbo.sp_tx_transfer_student_class 1,1,'test'");
foreach ([$office,$minh,$hai] as $session) $auth->closeSession($session['db_token']);
echo "PASS section isolation, enrollment, capacity, mixed roster, rollback, transfer, revocation\n";
