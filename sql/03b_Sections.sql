USE StudyHub_HQTCSDL;
GO
-- Một CSDL cho khoa CNTT. Chỉ suy ra danh sách học từ lớp hành chính khi chuyển đổi lần đầu.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF OBJECT_ID('dbo.course_sections') IS NULL
BEGIN
    CREATE TABLE dbo.course_sections (
        id INT IDENTITY PRIMARY KEY,
        section_code VARCHAR(60) NOT NULL UNIQUE,
        subject_id INT NOT NULL REFERENCES dbo.subjects(id),
        semester VARCHAR(20) NOT NULL REFERENCES dbo.semesters(semester_code),
        capacity INT NOT NULL CHECK(capacity>0),
        source_class_id INT NULL, -- dấu vết chuyển đổi, không cấp quyền
        UNIQUE(id, subject_id, semester)
    );
    CREATE TABLE dbo.enrollments (
        section_id INT NOT NULL,
        student_id INT NOT NULL REFERENCES dbo.students(id),
        subject_id INT NOT NULL,
        semester VARCHAR(20) NOT NULL,
        PRIMARY KEY(section_id,student_id),
        CONSTRAINT uq_enrollment UNIQUE(student_id,subject_id,semester),
        FOREIGN KEY(section_id,subject_id,semester) REFERENCES dbo.course_sections(id,subject_id,semester)
    );
    ALTER TABLE dbo.teaching_assignments DROP CONSTRAINT fk_ta_class, uq_teaching_assignment;
    ALTER TABLE dbo.teaching_assignments ALTER COLUMN class_id INT NULL;
    ALTER TABLE dbo.teaching_assignments ADD section_id INT NULL;
END;
GO
IF OBJECT_ID('dbo.fk_grades_enrollment','F') IS NULL
BEGIN
    ;WITH legacy AS (
        SELECT subject_id,semester,class_id FROM dbo.teaching_assignments
        UNION
        SELECT g.subject_id,g.semester,s.class_id FROM dbo.grades g JOIN dbo.students s ON s.id=g.student_id
    )
    INSERT dbo.course_sections(section_code,subject_id,semester,capacity,source_class_id)
    SELECT CONCAT('HP',x.subject_id,'-',x.semester,'-',COALESCE(x.class_id,0)),x.subject_id,x.semester,
           (SELECT MAX(n) FROM (VALUES (ISNULL(c.max_students,40)),(cnt.n)) v(n)),x.class_id
    FROM legacy x LEFT JOIN dbo.classes c ON c.id=x.class_id
    CROSS APPLY (SELECT COUNT(*) n FROM dbo.students WHERE ISNULL(class_id,0)=ISNULL(x.class_id,0)) cnt;

    UPDATE a SET section_id=h.id FROM dbo.teaching_assignments a
    JOIN dbo.course_sections h ON h.source_class_id=a.class_id AND h.subject_id=a.subject_id AND h.semester=a.semester;
    ALTER TABLE dbo.teaching_assignments ALTER COLUMN section_id INT NOT NULL;
    ALTER TABLE dbo.teaching_assignments ADD CONSTRAINT uq_section_teacher UNIQUE(section_id,teacher_id),
        CONSTRAINT fk_ta_section FOREIGN KEY(section_id,subject_id,semester)
        REFERENCES dbo.course_sections(id,subject_id,semester);

    INSERT dbo.enrollments(section_id,student_id,subject_id,semester)
    SELECT h.id,s.id,h.subject_id,h.semester
    FROM dbo.course_sections h JOIN dbo.students s ON ISNULL(s.class_id,0)=ISNULL(h.source_class_id,0)
    WHERE EXISTS (SELECT 1 FROM dbo.teaching_assignments a WHERE a.section_id=h.id)
       OR EXISTS (SELECT 1 FROM dbo.grades g WHERE g.student_id=s.id AND g.subject_id=h.subject_id AND g.semester=h.semester);

    -- Khóa tự nhiên: mỗi sinh viên chỉ học một lớp của cùng môn trong một kỳ.
    ALTER TABLE dbo.grades WITH CHECK ADD CONSTRAINT fk_grades_enrollment
        FOREIGN KEY(student_id,subject_id,semester) REFERENCES dbo.enrollments(student_id,subject_id,semester);
END;
UPDATE dbo.users
SET fullname = N'Giáo vụ Khoa CNTT'
WHERE id = 1 AND role = 'admin' AND fullname = N'Quản trị viên Hệ thống';
COMMIT;
GO
