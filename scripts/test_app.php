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
require_once APP_ROOT . '/app/services/AccountService.php';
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
    if ($role==='admin') $pages[]='Audit';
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
        $html = ob_get_clean();
        checkResult(strlen($html)>200,"Empty page $pageName");
        if ($pageName==='Audit') {
            checkResult(str_contains($html,'ID 1') && str_contains($html,'admin@studyhub.edu.vn')
                && str_contains($html,'studyhub-seed'), 'Audit page missing actor or system events');
        }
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
$termId = (int) array_column($sections->registrationTerms(),'id','semester_code')['2030-1'];
$reg = $sections->create('REG-A',3,'2030-1',1);
$parallel = $sections->create('REG-B',3,'2030-1',2);
expectDenied(50073,fn()=>$ownClasses->registerSelf($reg,false));
expectDenied(229,fn()=>$ownClasses->setRegistration($termId,true));
$sections->setRegistration($termId,true);
$mineById = fn()=>array_column($ownClasses->catalog(),null,'id');
checkResult($mineById()[$reg]['state']==='available','Missing registration catalog');
expectDenied(50072,fn()=>$ownClasses->changeRoster($reg,2,false));
expectDenied(50062,fn()=>$ownClasses->registerSelf($b,true));
$ownClasses->registerSelf($reg,false);
checkResult($mineById()[$reg]['state']==='joined' && $ownClasses->find($reg),'Registration not visible');
expectDenied(50063,fn()=>$ownClasses->registerSelf($parallel,false));
expectDenied(50064,fn()=>$sections->changeRoster($reg,2,false));
$_GET=['action'=>'registration'];
ob_start();
(new AssignmentController())->index();
$screen=ob_get_clean();
checkResult(str_contains($screen,'Hủy đăng ký') && str_contains($screen,'REG-A'),'Registration page');
$_GET=[];
$ownClasses->registerSelf($reg,true);
checkResult(!$ownClasses->find($reg),'Withdrawal failed');
$ownClasses->registerSelf($reg,false);
$sections->setRegistration($termId,false);
expectDenied(50073,fn()=>$ownClasses->registerSelf($reg,true));
checkResult(!$ownClasses->catalog(),'Closed registration catalog');
$sections->changeRoster($reg,1,true);
$currentTerm = (int) array_column($sections->registrationTerms(),'id','semester_code')['2025-1'];
$sections->setRegistration($currentTerm,true);
$graded = array_values(array_filter($ownClasses->catalog(),fn($r)=>$r['state']==='graded'));
checkResult(count($graded)>0,'Expected a graded enrollment for An');
expectDenied(50061,fn()=>$ownClasses->registerSelf((int)$graded[0]['id'],true));
$sections->setRegistration($currentTerm,false);
$past = array_values(array_filter($ownClasses->all(),fn($r)=>$r['semester']==='2024-1'));
checkResult(count($past)>0,'Expected a locked term for An');
expectDenied(50051,fn()=>$ownClasses->registerSelf((int)$past[0]['id'],true));
echo "PASS student cannot withdraw a graded or locked enrollment\n";
echo "PASS student registration, withdrawal, identity, capacity, duplicate, registration window\n";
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
$studentService = new StudentService();
checkResult($studentService->getStudentById(1)->getClassCode()==='CNTT02','Transfer class lookup');
$event = $adminConn->query("SELECT TOP 1 old_value,new_value FROM dbo.audit_logs
    WHERE action='TRANSFER_CLASS' AND record_id=1 ORDER BY id DESC")->fetch(PDO::FETCH_ASSOC);
checkResult($event['old_value']==='class=CNTT01' && $event['new_value']==='class=CNTT02','Transfer class audit');
checkResult((int)$adminConn->query("SELECT COUNT(*) FROM sys.columns
    WHERE object_id=OBJECT_ID('dbo.students') AND name='class_name'")->fetchColumn()===0,'Redundant class_name');
$studentService->addStudent(new Student(null,'TEST-CLASS-ID','Test Class',null,null,1,null,'Nam'));
$newId=(int)$adminConn->query("SELECT id FROM dbo.students WHERE student_code='TEST-CLASS-ID'")->fetchColumn();
checkResult($studentService->getStudentById($newId)->getClassCode()==='CNTT01','Student creation');
$studentService->updateStudent(new Student($newId,'TEST-CLASS-ID','Test Class',null,null,2,null,'Nam'));
checkResult($studentService->getStudentById($newId)->getClassCode()==='CNTT02','Student editing');
$adminConn->exec("UPDATE dbo.classes SET class_code='RENAMED-CLASS' WHERE id=2");
checkResult($studentService->getStudentById($newId)->getClassCode()==='RENAMED-CLASS','Class rename in profile');
checkResult((new GradeService())->getStudentByCode('TEST-CLASS-ID')['student_class']==='RENAMED-CLASS','Class rename in grades');
checkResult($studentService->searchStudents('TEST-CLASS-ID')[0]['class_code']==='RENAMED-CLASS','Class rename in search');
$adminConn->exec("UPDATE dbo.classes SET class_code='CNTT02' WHERE id=2");
$studentService->deleteStudent($newId);
echo "PASS normalized student class, creation, editing, transfer audit and class rename\n";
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
// The actor comes from the session, even if a caller supplies another email.
(new AccountService())->createUser('Audit test', 'actor-test@example.test', 'test-pass123', 'teacher',
    ['teacher_code'=>'GV-AUDIT'], $minh['user_email']);
foreach (['CREATE_TEACHER_ACCOUNT'=>$office, 'TRANSFER_CLASS'=>$office, 'ENROLL'=>$office,
          'UPDATE_GRADE'=>$minh, 'BATCH_IMPORT'=>$minh, 'CHANGE_PASSWORD'=>$studentSession] as $action=>$actor) {
    $log = $adminConn->query("SELECT TOP (1) * FROM dbo.v_audit_log_report
        WHERE action='$action' AND user_id=".(int)$actor['user_id']." ORDER BY id DESC")->fetch(PDO::FETCH_ASSOC);
    checkResult($log && $log['changed_by']===$actor['user_email'], "Wrong audit identity: $action");
}
echo "PASS audit actor IDs from authenticated sessions\n";
foreach ([$office,$minh,$hai] as $session) $auth->closeSession($session['db_token']);
echo "PASS section isolation, enrollment, capacity, mixed roster, rollback, transfer, revocation\n";
