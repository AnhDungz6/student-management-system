-- ============================================================================
-- 05_Views.sql
-- 5 Views (TV1 -> TV5) viết bằng T-SQL
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- [TV1 - View 1] Tổng quan sinh viên kèm thông tin lớp, tín chỉ tích lũy và GPA
CREATE OR ALTER VIEW dbo.v_student_overview AS
SELECT
    s.id,
    s.user_id,
    s.student_code,
    s.full_name,
    s.email,
    s.phone,
    s.class_id,
    c.class_code,
    c.class_name AS class_full_name,
    s.date_of_birth,
    s.gender,
    COUNT(g.id) AS total_subjects,
    ISNULL(SUM(CASE WHEN g.score >= 4.00 THEN sub.credits ELSE 0 END), 0) AS earned_credits,
    dbo.fn_calc_student_gpa(s.id) AS gpa
FROM dbo.v_visible_students s
LEFT JOIN dbo.classes  c   ON c.id   = s.class_id
LEFT JOIN dbo.v_visible_grades   g   ON g.student_id = s.id
LEFT JOIN dbo.subjects sub ON sub.id = g.subject_id
GROUP BY
    s.id, s.user_id, s.student_code, s.full_name, s.email, s.phone,
    s.class_id, c.class_code, c.class_name, s.date_of_birth, s.gender;
GO

-- [TV2 - View 2] Thống kê môn học (số SV học, điểm TB, min/max, tỷ lệ qua môn)
CREATE OR ALTER VIEW dbo.v_subject_statistics AS
SELECT
    sub.id,
    sub.code,
    sub.name,
    sub.credits,
    COUNT(DISTINCT g.student_id) AS student_count,
    COUNT(g.id) AS grade_count,
    CAST(ISNULL(ROUND(AVG(g.score), 2), 0.00) AS DECIMAL(4,2)) AS avg_score,
    ISNULL(MAX(g.score), 0.00) AS max_score,
    ISNULL(MIN(g.score), 0.00) AS min_score,
    dbo.fn_get_subject_pass_rate(sub.id) AS pass_rate
FROM dbo.subjects sub
LEFT JOIN dbo.v_visible_grades g ON g.subject_id = sub.id
GROUP BY sub.id, sub.code, sub.name, sub.credits;
GO

-- [TV3 - View 3] Bảng điểm chi tiết (SV, lớp, môn, học kỳ, điểm số, điểm chữ, trạng thái)
CREATE OR ALTER VIEW dbo.v_grade_details AS
SELECT
    g.id,
    g.student_id,
    s.user_id AS student_user_id,
    s.student_code,
    s.full_name AS student_name,
    g.section_id, g.section_code, s.class_id,
    g.section_code AS student_class, c.class_code AS administrative_class,
    g.subject_id,
    sub.code AS subject_code,
    sub.name AS subject_name,
    sub.credits,
    g.semester,
    g.score,
    dbo.fn_score_to_letter(g.score) AS letter_grade,
    CASE WHEN g.score >= 4.00 THEN N'Đạt' ELSE N'Trượt' END AS result_label,
    g.status,
    g.updated_at
FROM dbo.v_visible_grades g
INNER JOIN dbo.v_visible_students s   ON s.id   = g.student_id
LEFT  JOIN dbo.classes  c   ON c.id   = s.class_id
INNER JOIN dbo.subjects sub ON sub.id = g.subject_id;
GO

-- [TV4 - View 4] Bảng xếp hạng GPA và xếp loại học lực theo sinh viên
CREATE OR ALTER VIEW dbo.v_student_gpa_ranking AS
SELECT
    s.id AS student_id,
    s.student_code,
    s.full_name,
    s.class_id,
    c.class_code,
    COUNT(g.id) AS graded_subjects,
    ISNULL(SUM(CASE WHEN g.score >= 4.00 THEN sub.credits ELSE 0 END), 0) AS earned_credits,
    dbo.fn_calc_student_gpa(s.id) AS gpa,
    CASE
        WHEN COUNT(g.id) = 0 THEN N'Chưa có điểm'
        WHEN dbo.fn_calc_student_gpa(s.id) >= 9.00 THEN N'Xuất sắc'
        WHEN dbo.fn_calc_student_gpa(s.id) >= 8.00 THEN N'Giỏi'
        WHEN dbo.fn_calc_student_gpa(s.id) >= 6.50 THEN N'Khá'
        WHEN dbo.fn_calc_student_gpa(s.id) >= 5.00 THEN N'Trung bình'
        ELSE N'Yếu'
    END AS academic_rank
FROM dbo.v_visible_students s
LEFT JOIN dbo.classes  c   ON c.id   = s.class_id
LEFT JOIN dbo.v_visible_grades   g   ON g.student_id = s.id
LEFT JOIN dbo.subjects sub ON sub.id = g.subject_id
GROUP BY s.id, s.student_code, s.full_name, s.class_id, c.class_code;
GO

-- [TV5 - View 5] Nhật ký kiểm toán hệ thống (Audit Logs)
CREATE OR ALTER VIEW dbo.v_audit_log_report AS
SELECT
    a.id,
    a.table_name,
    a.action,
    a.record_id,
    a.old_value,
    a.new_value,
    a.user_id, a.changed_by,
    COALESCE(u.fullname, a.changed_by) AS actor_name,
    COALESCE(u.role, CASE WHEN a.changed_by IN (N'system',N'studyhub-seed') THEN 'system' ELSE 'unlinked' END) AS actor_role,
    a.changed_at
FROM dbo.audit_logs a
LEFT JOIN dbo.users u ON u.id = a.user_id;
GO

-- Danh mục đăng ký chỉ trả thông tin công khai và trạng thái của chính sinh viên.
CREATE OR ALTER VIEW dbo.v_registration AS
SELECT h.id,h.section_code,m.name AS subject_name,m.code AS subject_code,m.credits,
       k.semester_code AS semester,h.capacity,
       (SELECT COUNT(*) FROM dbo.enrollments e WHERE e.section_id=h.id) AS occupied,
       (SELECT STRING_AGG(t.full_name,N', ') FROM dbo.teaching_assignments ta
          JOIN dbo.teachers t ON t.id=ta.teacher_id WHERE ta.section_id=h.id) AS instructors,
       CASE WHEN g.id IS NOT NULL THEN 'graded' WHEN mine.id IS NOT NULL THEN 'joined'
            WHEN EXISTS(SELECT 1 FROM dbo.enrollments e JOIN dbo.course_sections x ON x.id=e.section_id
                        WHERE e.student_id=s.id AND x.subject_id=h.subject_id AND x.semester_id=k.id)
            THEN 'duplicate' ELSE 'available' END AS state
FROM dbo.fn_session_user() a JOIN dbo.students s ON s.user_id=a.user_id
CROSS JOIN dbo.course_sections h
JOIN dbo.semesters k ON k.id=h.semester_id
JOIN dbo.subjects m ON m.id=h.subject_id
LEFT JOIN dbo.enrollments mine ON mine.section_id=h.id AND mine.student_id=s.id
LEFT JOIN dbo.grades g ON g.enrollment_id=mine.id
WHERE a.role='student' AND k.status='open' AND k.registration_open=1;
GO
