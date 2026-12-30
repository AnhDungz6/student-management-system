USE StudyHub_HQTCSDL;
GO
-- Nâng cấp một lần. Dùng lệnh theo từng giai đoạn vì sau khi nâng cấp các cột cũ không còn.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF COL_LENGTH('dbo.grades','enrollment_id') IS NULL
BEGIN
    IF OBJECT_ID('dbo.course_sections','U') IS NULL
    BEGIN
    EXEC sys.sp_executesql N'CREATE TABLE dbo.course_sections (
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
    ALTER TABLE dbo.teaching_assignments ADD section_id INT NULL;';
    EXEC sys.sp_executesql N';WITH legacy AS (
        SELECT subject_id,semester,class_id FROM dbo.teaching_assignments
        UNION
        SELECT g.subject_id,g.semester,s.class_id FROM dbo.grades g JOIN dbo.students s ON s.id=g.student_id
    )
    INSERT dbo.course_sections(section_code,subject_id,semester,capacity,source_class_id)
    SELECT CONCAT(''HP'',x.subject_id,''-'',x.semester,''-'',COALESCE(x.class_id,0)),x.subject_id,x.semester,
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
        FOREIGN KEY(student_id,subject_id,semester) REFERENCES dbo.enrollments(student_id,subject_id,semester);';
    END;

    IF EXISTS (SELECT 1 FROM dbo.semesters WHERE semester_code NOT LIKE '[1-9][0-9][0-9][0-9]-[123]'
               OR LEFT(semester_code,4)='9999')
        THROW 51006, N'Cần đối chiếu mã kỳ cũ với năm học và kỳ 1, 2 hoặc 3 trước khi nâng cấp.',1;

    -- Khóa ghi trong lúc đối chiếu. Giữ nguyên mã lớp, mã phân công, mã điểm và thời điểm cập nhật.
    DROP TRIGGER IF EXISTS dbo.trg_grades_before_update, dbo.trg_grades_after_update_log,
        dbo.trg_grades_guard_semester, dbo.trg_course_sections_guard_semester, dbo.trg_teaching_assignments_guard_semester;
    ALTER TABLE dbo.semesters ADD academic_year_id INT NULL, term_no TINYINT NULL;
    ALTER TABLE dbo.course_sections ADD semester_id INT NULL;
    ALTER TABLE dbo.enrollments ADD id INT IDENTITY;
    ALTER TABLE dbo.grades ADD enrollment_id INT NULL;
    EXEC sys.sp_executesql N'INSERT dbo.academic_years(id)
    SELECT DISTINCT CONVERT(INT,LEFT(semester_code,4)) FROM dbo.semesters;
    UPDATE dbo.semesters SET academic_year_id=CONVERT(INT,LEFT(semester_code,4)),term_no=CONVERT(TINYINT,RIGHT(semester_code,1));
    UPDATE h SET semester_id=k.id FROM dbo.course_sections h JOIN dbo.semesters k ON k.semester_code=h.semester;
    UPDATE g SET enrollment_id=e.id FROM dbo.grades g JOIN dbo.enrollments e
       ON e.student_id=g.student_id AND e.subject_id=g.subject_id AND e.semester=g.semester;
    IF EXISTS(SELECT 1 FROM dbo.grades WHERE enrollment_id IS NULL)
        THROW 51007,N''Không tìm thấy lượt học tương ứng với điểm cũ.'',1;';

    -- Chỉ gỡ những khóa của lược đồ cũ. Một số do SQL Server tự đặt tên.
    DECLARE @ddl NVARCHAR(MAX)=N'';
    SELECT @ddl+=N'ALTER TABLE dbo.'+QUOTENAME(OBJECT_NAME(parent_object_id))+N' DROP CONSTRAINT '+QUOTENAME(name)+N';'
    FROM sys.foreign_keys WHERE
        (parent_object_id=OBJECT_ID('dbo.enrollments') AND referenced_object_id=OBJECT_ID('dbo.course_sections'))
        OR (parent_object_id=OBJECT_ID('dbo.course_sections') AND referenced_object_id=OBJECT_ID('dbo.semesters'))
        OR (parent_object_id=OBJECT_ID('dbo.teaching_assignments') AND referenced_object_id<>OBJECT_ID('dbo.teachers'))
        OR parent_object_id=OBJECT_ID('dbo.grades');
    EXEC sys.sp_executesql @ddl;
    SET @ddl=N'';
    SELECT @ddl+=N'ALTER TABLE dbo.'+QUOTENAME(OBJECT_NAME(c.parent_object_id))+N' DROP CONSTRAINT '+QUOTENAME(c.name)+N';'
    FROM sys.key_constraints c
    WHERE (c.parent_object_id=OBJECT_ID('dbo.enrollments') AND c.type='PK')
       OR (c.parent_object_id=OBJECT_ID('dbo.course_sections') AND c.type='UQ' AND INDEX_COL('dbo.course_sections',c.unique_index_id,3)='semester')
       OR (c.parent_object_id=OBJECT_ID('dbo.semesters') AND c.type='UQ' AND INDEX_COL('dbo.semesters',c.unique_index_id,1)='semester_code');
    SELECT @ddl+=N'ALTER TABLE dbo.semesters DROP CONSTRAINT '+QUOTENAME(name)+N';'
    FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID('dbo.semesters') AND definition LIKE '%semester_code%';
    EXEC sys.sp_executesql @ddl;
    DROP INDEX IF EXISTS idx_grades_semester_status ON dbo.grades;
    ALTER TABLE dbo.grades DROP CONSTRAINT uq_grades_student_subject_sem,df_grades_semester;
    ALTER TABLE dbo.teaching_assignments DROP CONSTRAINT df_ta_semester;
    ALTER TABLE dbo.enrollments DROP CONSTRAINT uq_enrollment;
    EXEC sys.sp_executesql N'ALTER TABLE dbo.grades DROP COLUMN student_id,subject_id,semester;
    ALTER TABLE dbo.teaching_assignments DROP COLUMN class_id,subject_id,semester;
    ALTER TABLE dbo.enrollments DROP COLUMN subject_id,semester;
    ALTER TABLE dbo.course_sections DROP COLUMN semester,source_class_id;
    ALTER TABLE dbo.semesters DROP COLUMN semester_code;
    ALTER TABLE dbo.semesters ALTER COLUMN academic_year_id INT NOT NULL;
    ALTER TABLE dbo.semesters ALTER COLUMN term_no TINYINT NOT NULL;
    ALTER TABLE dbo.semesters ADD FOREIGN KEY(academic_year_id) REFERENCES dbo.academic_years(id),
        CONSTRAINT uq_year_term UNIQUE(academic_year_id,term_no),CHECK(term_no BETWEEN 1 AND 3);
    ALTER TABLE dbo.semesters ADD semester_code AS CONVERT(VARCHAR(20),CONCAT(academic_year_id,''-'',term_no)) PERSISTED UNIQUE;
    ALTER TABLE dbo.course_sections ALTER COLUMN semester_id INT NOT NULL;
    ALTER TABLE dbo.course_sections ADD FOREIGN KEY(semester_id) REFERENCES dbo.semesters(id);
    CREATE INDEX ix_section_term ON dbo.course_sections(semester_id,subject_id);
    ALTER TABLE dbo.teaching_assignments ADD FOREIGN KEY(section_id) REFERENCES dbo.course_sections(id);
    ALTER TABLE dbo.enrollments ADD PRIMARY KEY(id),CONSTRAINT uq_section_student UNIQUE(section_id,student_id),
        FOREIGN KEY(section_id) REFERENCES dbo.course_sections(id);
    CREATE INDEX ix_enrollment_student ON dbo.enrollments(student_id,section_id);
    ALTER TABLE dbo.grades ALTER COLUMN enrollment_id INT NOT NULL;
    ALTER TABLE dbo.grades ADD CONSTRAINT uq_grade_enrollment UNIQUE(enrollment_id),
        CONSTRAINT fk_grades_enrollment FOREIGN KEY(enrollment_id) REFERENCES dbo.enrollments(id);';
END;
UPDATE dbo.users
SET fullname = N'Giáo vụ Khoa CNTT'
WHERE id = 1 AND role = 'admin' AND fullname = N'Quản trị viên Hệ thống';
COMMIT;
GO
