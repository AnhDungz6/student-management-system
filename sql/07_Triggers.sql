-- ============================================================================
-- 07_Triggers.sql
-- 11 Triggers xử lý theo tập bản ghi (set-based, hỗ trợ thao tác nhiều dòng)
-- ============================================================================
USE StudyHub_HQTCSDL;
GO

-- [TV1 - Trigger 1] Tự động tăng sĩ số lớp khi thêm 1 hoặc nhiều sinh viên
CREATE OR ALTER TRIGGER dbo.trg_students_after_insert
ON dbo.students
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted WHERE class_id IS NOT NULL) RETURN;

    UPDATE c
    SET c.current_students = c.current_students + agg.cnt
    FROM dbo.classes c
    INNER JOIN (
        SELECT class_id, COUNT(*) AS cnt
        FROM inserted
        WHERE class_id IS NOT NULL
        GROUP BY class_id
    ) agg ON agg.class_id = c.id;
END;
GO

-- [TV1 - Trigger 2] Tự động đồng bộ sĩ số khi chuyển lớp cho 1 hoặc nhiều sinh viên
CREATE OR ALTER TRIGGER dbo.trg_students_after_update
ON dbo.students
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(class_id) RETURN;

    ;WITH ClassDelta AS (
        SELECT d.class_id, -COUNT(*) AS delta
        FROM deleted d
        INNER JOIN inserted i ON i.id = d.id
        WHERE d.class_id IS NOT NULL
          AND ISNULL(d.class_id, -1) <> ISNULL(i.class_id, -1)
        GROUP BY d.class_id

        UNION ALL

        SELECT i.class_id, COUNT(*) AS delta
        FROM inserted i
        INNER JOIN deleted d ON d.id = i.id
        WHERE i.class_id IS NOT NULL
          AND ISNULL(d.class_id, -1) <> ISNULL(i.class_id, -1)
        GROUP BY i.class_id
    ),
    AggDelta AS (
        SELECT class_id, SUM(delta) AS net_delta
        FROM ClassDelta
        GROUP BY class_id
    )
    UPDATE c
    SET c.current_students = CASE
            WHEN c.current_students + a.net_delta < 0 THEN 0
            ELSE c.current_students + a.net_delta
        END
    FROM dbo.classes c
    INNER JOIN AggDelta a ON a.class_id = c.id;
END;
GO

-- [TV1 - Trigger 3] Tự động giảm sĩ số lớp khi xóa 1 hoặc nhiều sinh viên
CREATE OR ALTER TRIGGER dbo.trg_students_after_delete
ON dbo.students
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM deleted WHERE class_id IS NOT NULL) RETURN;

    UPDATE c
    SET c.current_students = CASE
            WHEN c.current_students - agg.cnt < 0 THEN 0
            ELSE c.current_students - agg.cnt
        END
    FROM dbo.classes c
    INNER JOIN (
        SELECT class_id, COUNT(*) AS cnt
        FROM deleted
        WHERE class_id IS NOT NULL
        GROUP BY class_id
    ) agg ON agg.class_id = c.id;
END;
GO

-- [TV2 - Trigger 4] Chặn xóa môn học nếu môn học đã có bản ghi điểm
CREATE OR ALTER TRIGGER dbo.trg_subjects_before_delete
ON dbo.subjects
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        JOIN dbo.course_sections h ON h.subject_id=d.id
        JOIN dbo.enrollments e ON e.section_id=h.id
        JOIN dbo.grades g ON g.enrollment_id=e.id
    )
    BEGIN
        THROW 50020, N'Không thể xóa môn học vì đã có sinh viên được ghi nhận điểm!', 1;
    END

    DELETE s
    FROM dbo.subjects s
    INNER JOIN deleted d ON s.id = d.id;
END;
GO

-- [TV3 - Trigger 5] Kiểm tra điểm 0-10 & chặn sửa khi điểm đã bị khóa (status = 'locked')
CREATE OR ALTER TRIGGER dbo.trg_grades_before_update
ON dbo.grades
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted WHERE score < 0 OR score > 10)
        THROW 50021, N'Điểm số không hợp lệ! Vui lòng nhập điểm từ 0 đến 10.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.id = d.id
        WHERE d.status='locked' OR EXISTS (
            SELECT 1 FROM dbo.semesters k WITH(HOLDLOCK)
            JOIN dbo.course_sections h ON h.semester_id=k.id
            JOIN dbo.enrollments e ON e.section_id=h.id
            WHERE e.id IN (d.enrollment_id,i.enrollment_id) AND k.status='locked'
        )
    )
        THROW 50022, N'Bản ghi điểm đã bị khóa (locked), không thể chỉnh sửa!', 1;

    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.id=i.id WHERE i.enrollment_id<>d.enrollment_id)
        THROW 50070, N'Không thể chuyển điểm sang lượt học khác.',1;

    UPDATE g
    SET g.score      = i.score,
        g.status     = i.status,
        g.updated_at = SYSDATETIME()
    FROM dbo.grades g
    INNER JOIN inserted i ON i.id = g.id;
END;
GO

-- Bảo vệ cả dòng chưa tồn tại khi chốt và thao tác xóa dây chuyền từ bảng sinh viên.
CREATE OR ALTER TRIGGER dbo.trg_grades_guard_semester
ON dbo.grades AFTER INSERT, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted WHERE status='locked') OR EXISTS (
        SELECT 1 FROM dbo.semesters k WITH(HOLDLOCK)
        JOIN dbo.course_sections h ON h.semester_id=k.id
        JOIN dbo.enrollments e ON e.section_id=h.id
        JOIN (SELECT enrollment_id FROM inserted UNION SELECT enrollment_id FROM deleted) t ON t.enrollment_id=e.id
        WHERE k.status='locked'
    )
        THROW 50053, N'Không thể thêm hoặc xóa điểm của học kỳ đã khóa!', 1;
END;
GO

-- [TV4 - Trigger 6] Tự động ghi lịch sử thay đổi điểm vào audit_logs (hỗ trợ nhiều dòng)
CREATE OR ALTER TRIGGER dbo.trg_grades_after_update_log
ON dbo.grades
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_actor_id INT, @v_actor NVARCHAR(100) = ORIGINAL_LOGIN();
    SELECT @v_actor_id=user_id, @v_actor=email FROM dbo.fn_session_user();

    INSERT INTO dbo.audit_logs (table_name, action, record_id, old_value, new_value, user_id, changed_by)
    SELECT
        'grades',
        'UPDATE_GRADE',
        i.id,
        CONCAT(N'score=', CAST(d.score AS NVARCHAR(10)), N', status=', d.status),
        CONCAT(N'score=', CAST(i.score AS NVARCHAR(10)), N', status=', i.status),
        @v_actor_id, @v_actor
    FROM inserted i
    INNER JOIN deleted d ON d.id = i.id
    WHERE i.score <> d.score OR i.status <> d.status;
END;
GO

-- [TV5 - Trigger 7] Không cho phép xóa tài khoản Giáo vụ khoa (admin) cuối cùng
CREATE OR ALTER TRIGGER dbo.trg_users_before_delete
ON dbo.users
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM deleted WHERE role = 'admin')
    BEGIN
        DECLARE @v_total_admins  INT;
        DECLARE @v_delete_admins INT;

        SELECT @v_total_admins  = COUNT(*) FROM dbo.users WHERE role = 'admin';
        SELECT @v_delete_admins = COUNT(*) FROM deleted   WHERE role = 'admin';

        IF (@v_total_admins - @v_delete_admins) <= 0
            THROW 50023, N'Không thể xóa tài khoản Giáo vụ khoa (admin) cuối cùng của hệ thống!', 1;
    END

    DELETE u
    FROM dbo.users u
    INNER JOIN deleted d ON u.id = d.id;
END;
GO

-- Kiểm tra cả kỳ cũ và kỳ mới để không thể đổi kỳ nhằm sửa dữ liệu đã chốt.
CREATE OR ALTER TRIGGER dbo.trg_course_sections_guard_semester
ON dbo.course_sections
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM dbo.semesters k WITH (HOLDLOCK)
        JOIN (SELECT semester_id FROM inserted UNION SELECT semester_id FROM deleted) t ON t.semester_id=k.id
        WHERE k.status = 'locked'
    )
        THROW 50066, N'Không thể thay đổi lớp học phần của học kỳ đã khóa.', 1;
    IF EXISTS(SELECT 1 FROM inserted i JOIN deleted d ON d.id=i.id
              WHERE (i.semester_id<>d.semester_id OR i.subject_id<>d.subject_id)
                AND (EXISTS(SELECT 1 FROM dbo.enrollments e WITH(HOLDLOCK) WHERE e.section_id=i.id)
                  OR EXISTS(SELECT 1 FROM dbo.teaching_assignments a WITH(HOLDLOCK) WHERE a.section_id=i.id)))
        THROW 50071,N'Lớp đã phân công hoặc có sinh viên không thể đổi môn hay học kỳ.',1;
    IF EXISTS(SELECT 1 FROM inserted i WHERE i.capacity<(SELECT COUNT(*) FROM dbo.enrollments e WITH(HOLDLOCK) WHERE e.section_id=i.id))
        THROW 50064,N'Sức chứa nhỏ hơn sĩ số hiện tại.',1;
END;
GO

-- Kiểm tra cả kỳ cũ và kỳ mới để không thể đổi kỳ nhằm sửa dữ liệu đã chốt.
CREATE OR ALTER TRIGGER dbo.trg_teaching_assignments_guard_semester
ON dbo.teaching_assignments
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM dbo.semesters k WITH (HOLDLOCK)
        JOIN dbo.course_sections h ON h.semester_id=k.id
        JOIN (SELECT section_id FROM inserted UNION SELECT section_id FROM deleted) t ON t.section_id=h.id
        WHERE k.status = 'locked'
    )
        THROW 50067, N'Không thể thay đổi phân công giảng dạy của học kỳ đã khóa.', 1;
END;
GO

-- Bảo vệ cả thao tác trực tiếp nhiều dòng, kể cả khi hai lớp cùng môn thuộc cùng kỳ.
CREATE OR ALTER TRIGGER dbo.trg_enrollments_guard
ON dbo.enrollments AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.id=i.id
               WHERE i.student_id<>d.student_id OR i.section_id<>d.section_id)
        THROW 50070,N'Không thể đổi sinh viên hay lớp của lượt học hiện có.',1;
    IF EXISTS (SELECT 1 FROM (SELECT section_id FROM inserted UNION SELECT section_id FROM deleted) t
               JOIN dbo.course_sections h WITH(UPDLOCK,HOLDLOCK) ON h.id=t.section_id
               JOIN dbo.semesters k WITH(HOLDLOCK) ON k.id=h.semester_id WHERE k.status='locked')
        THROW 50051,N'Học kỳ đã khóa.',1;
    IF EXISTS (SELECT 1 FROM dbo.enrollments e WITH(UPDLOCK,HOLDLOCK)
               JOIN dbo.course_sections h ON h.id=e.section_id
               WHERE e.student_id IN (SELECT student_id FROM inserted)
               GROUP BY e.student_id,h.subject_id,h.semester_id HAVING COUNT(*)>1)
        THROW 50063,N'Sinh viên đã học môn này trong kỳ.',1;
    IF EXISTS (SELECT 1 FROM dbo.course_sections h JOIN dbo.enrollments e WITH(UPDLOCK,HOLDLOCK) ON e.section_id=h.id
               WHERE h.id IN (SELECT section_id FROM inserted) GROUP BY h.id,h.capacity HAVING COUNT(*)>h.capacity)
        THROW 50064,N'Lớp học phần đã đủ sĩ số.',1;
END;
GO
