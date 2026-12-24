-- =====================================================
-- 01_CREATE_DATABASE_SCHEMAS
-- Purpose: Create the schemas for the data warehouse
-- =====================================================

-- 1. Bronze: Raw data imported from Supabase
CREATE SCHEMA IF NOT EXISTS workspace.bronze;

-- 2. Staging: Initial preparation of source data
CREATE SCHEMA IF NOT EXISTS workspace.staging;

-- 3. Silver: Cleaned and reconciled data
CREATE SCHEMA IF NOT EXISTS workspace.silver;

-- 4. Gold: Final analytical data warehouse
CREATE SCHEMA IF NOT EXISTS workspace.gold;

SHOW SCHEMAS IN workspace;

-- =====================================================
-- 02_BRONZE_EXTRACTION
-- Purpose: Connect to the Supabase source database
-- =====================================================

CREATE FOREIGN CATALOG IF NOT EXISTS supabase_source
USING CONNECTION enrolment
OPTIONS (database 'postgres');

SHOW SCHEMAS IN supabase_source;

-- =====================================================
-- COPY SOURCE TABLES INTO BRONZE
-- =====================================================

CREATE OR REPLACE TABLE workspace.bronze.registrar_course
AS SELECT * FROM supabase_source.registrar.course;

CREATE OR REPLACE TABLE workspace.bronze.registrar_section
AS SELECT * FROM supabase_source.registrar.section;

CREATE OR REPLACE TABLE workspace.bronze.student
AS SELECT * FROM supabase_source.registrar.student;

CREATE OR REPLACE TABLE workspace.bronze.registrar_enrollment
AS SELECT * FROM supabase_source.registrar.enrollment;

CREATE OR REPLACE TABLE workspace.bronze.dept_office_learner
AS SELECT * FROM supabase_source.dept_office.learner;

CREATE OR REPLACE TABLE workspace.bronze.dept_office_class_offering
AS SELECT * FROM supabase_source.dept_office.class_offering;

CREATE OR REPLACE TABLE workspace.bronze.dept_office_registration
AS SELECT * FROM supabase_source.dept_office.registration;

SHOW TABLES IN workspace.bronze;

-- =====================================================
-- BRONZE ROW COUNT VALIDATION
-- =====================================================

SELECT 'registrar_course' AS table_name, COUNT(*) AS row_count
FROM workspace.bronze.registrar_course

UNION ALL

SELECT 'registrar_section', COUNT(*)
FROM workspace.bronze.registrar_section

UNION ALL

SELECT 'student', COUNT(*)
FROM workspace.bronze.student

UNION ALL

SELECT 'registrar_enrollment', COUNT(*)
FROM workspace.bronze.registrar_enrollment

UNION ALL

SELECT 'dept_office_learner', COUNT(*)
FROM workspace.bronze.dept_office_learner

UNION ALL

SELECT 'dept_office_class_offering', COUNT(*)
FROM workspace.bronze.dept_office_class_offering

UNION ALL

SELECT 'dept_office_registration', COUNT(*)
FROM workspace.bronze.dept_office_registration;

-- =====================================================
-- 03_STAGING_PREPARATION
-- SOURCE STRUCTURE INSPECTION
-- Purpose: Inspect the original Bronze table columns
-- =====================================================
DESCRIBE TABLE workspace.bronze.student;

DESCRIBE TABLE workspace.bronze.registrar_course;

DESCRIBE TABLE workspace.bronze.registrar_section;

DESCRIBE TABLE workspace.bronze.registrar_enrollment;

DESCRIBE TABLE workspace.bronze.dept_office_learner;

DESCRIBE TABLE workspace.bronze.dept_office_class_offering;

DESCRIBE TABLE workspace.bronze.dept_office_registration;

-- =====================================================
-- 03_STAGING_PREPARATION
-- Purpose: Create staging copies of all Bronze tables
-- =====================================================

CREATE OR REPLACE TABLE workspace.staging.stg_registrar_student AS
SELECT * FROM workspace.bronze.student;

CREATE OR REPLACE TABLE workspace.staging.stg_registrar_course AS
SELECT * FROM workspace.bronze.registrar_course;

CREATE OR REPLACE TABLE workspace.staging.stg_registrar_section AS
SELECT * FROM workspace.bronze.registrar_section;

CREATE OR REPLACE TABLE workspace.staging.stg_registrar_enrollment AS
SELECT * FROM workspace.bronze.registrar_enrollment;

CREATE OR REPLACE TABLE workspace.staging.stg_dept_learner AS
SELECT * FROM workspace.bronze.dept_office_learner;

CREATE OR REPLACE TABLE workspace.staging.stg_dept_class_offering AS
SELECT * FROM workspace.bronze.dept_office_class_offering;

CREATE OR REPLACE TABLE workspace.staging.stg_dept_registration AS
SELECT * FROM workspace.bronze.dept_office_registration;

-- =====================================================
-- STAGING ROW COUNT VALIDATION
-- =====================================================

SELECT 'stg_registrar_student' AS table_name, COUNT(*) AS row_count
FROM workspace.staging.stg_registrar_student

UNION ALL

SELECT 'stg_registrar_course', COUNT(*)
FROM workspace.staging.stg_registrar_course

UNION ALL

SELECT 'stg_registrar_section', COUNT(*)
FROM workspace.staging.stg_registrar_section

UNION ALL

SELECT 'stg_registrar_enrollment', COUNT(*)
FROM workspace.staging.stg_registrar_enrollment

UNION ALL

SELECT 'stg_dept_learner', COUNT(*)
FROM workspace.staging.stg_dept_learner

UNION ALL

SELECT 'stg_dept_class_offering', COUNT(*)
FROM workspace.staging.stg_dept_class_offering

UNION ALL

SELECT 'stg_dept_registration', COUNT(*)
FROM workspace.staging.stg_dept_registration;

-- =====================================================
-- STAGING TABLE VERIFICATION
-- Purpose: Confirm all seven staging tables exist
-- =====================================================

SHOW TABLES IN workspace.staging;

-- =====================================================
-- 04_DATA_CLEANING_AND_NULL_HANDLING
-- Purpose: Identify missing values before cleaning
-- =====================================================

SELECT
    'registrar_student' AS table_name,
    SUM(CASE WHEN first_name IS NULL THEN 1 ELSE 0 END) AS null_first_name,
    SUM(CASE WHEN last_name IS NULL THEN 1 ELSE 0 END) AS null_last_name,
    SUM(CASE WHEN email IS NULL THEN 1 ELSE 0 END) AS null_email,
    SUM(CASE WHEN date_of_birth IS NULL THEN 1 ELSE 0 END) AS null_date_of_birth,
    SUM(CASE WHEN major IS NULL THEN 1 ELSE 0 END) AS null_major,
    SUM(CASE WHEN advisor_notes IS NULL THEN 1 ELSE 0 END) AS null_advisor_notes
FROM workspace.staging.stg_registrar_student;

SELECT
    'registrar_course' AS table_name,
    SUM(CASE WHEN course_code IS NULL THEN 1 ELSE 0 END) AS null_course_code,
    SUM(CASE WHEN title IS NULL THEN 1 ELSE 0 END) AS null_title,
    SUM(CASE WHEN description IS NULL THEN 1 ELSE 0 END) AS null_description,
    SUM(CASE WHEN credits IS NULL THEN 1 ELSE 0 END) AS null_credits
FROM workspace.staging.stg_registrar_course;

SELECT
    'registrar_section' AS table_name,
    SUM(CASE WHEN course_id IS NULL THEN 1 ELSE 0 END) AS null_course_id,
    SUM(CASE WHEN section_number IS NULL THEN 1 ELSE 0 END) AS null_section_number,
    SUM(CASE WHEN semester IS NULL THEN 1 ELSE 0 END) AS null_semester,
    SUM(CASE WHEN academic_year IS NULL THEN 1 ELSE 0 END) AS null_academic_year,
    SUM(CASE WHEN instructor_name IS NULL THEN 1 ELSE 0 END) AS null_instructor_name,
    SUM(CASE WHEN capacity IS NULL THEN 1 ELSE 0 END) AS null_capacity,
    SUM(CASE WHEN classroom IS NULL THEN 1 ELSE 0 END) AS null_classroom
FROM workspace.staging.stg_registrar_section;

SELECT
    'registrar_enrollment' AS table_name,
    SUM(CASE WHEN student_id IS NULL THEN 1 ELSE 0 END) AS null_student_id,
    SUM(CASE WHEN section_id IS NULL THEN 1 ELSE 0 END) AS null_section_id,
    SUM(CASE WHEN enrollment_date IS NULL THEN 1 ELSE 0 END) AS null_enrollment_date,
    SUM(CASE WHEN status IS NULL THEN 1 ELSE 0 END) AS null_status,
    SUM(CASE WHEN grade IS NULL THEN 1 ELSE 0 END) AS null_grade
FROM workspace.staging.stg_registrar_enrollment;

SELECT
    'dept_office_learner' AS table_name,
    SUM(CASE WHEN first_name IS NULL THEN 1 ELSE 0 END) AS null_first_name,
    SUM(CASE WHEN last_name IS NULL THEN 1 ELSE 0 END) AS null_last_name,
    SUM(CASE WHEN email IS NULL THEN 1 ELSE 0 END) AS null_email,
    SUM(CASE WHEN program IS NULL THEN 1 ELSE 0 END) AS null_program
FROM workspace.staging.stg_dept_learner;

SELECT
    'dept_office_class_offering' AS table_name,
    SUM(CASE WHEN course_code IS NULL THEN 1 ELSE 0 END) AS null_course_code,
    SUM(CASE WHEN title IS NULL THEN 1 ELSE 0 END) AS null_title,
    SUM(CASE WHEN description IS NULL THEN 1 ELSE 0 END) AS null_description,
    SUM(CASE WHEN credits IS NULL THEN 1 ELSE 0 END) AS null_credits,
    SUM(CASE WHEN section_number IS NULL THEN 1 ELSE 0 END) AS null_section_number,
    SUM(CASE WHEN semester IS NULL THEN 1 ELSE 0 END) AS null_semester,
    SUM(CASE WHEN academic_year IS NULL THEN 1 ELSE 0 END) AS null_academic_year,
    SUM(CASE WHEN instructor_name IS NULL THEN 1 ELSE 0 END) AS null_instructor_name,
    SUM(CASE WHEN capacity IS NULL THEN 1 ELSE 0 END) AS null_capacity
FROM workspace.staging.stg_dept_class_offering;

SELECT
    'dept_office_registration' AS table_name,
    SUM(CASE WHEN learner_id IS NULL THEN 1 ELSE 0 END) AS null_learner_id,
    SUM(CASE WHEN offering_id IS NULL THEN 1 ELSE 0 END) AS null_offering_id,
    SUM(CASE WHEN registration_status IS NULL THEN 1 ELSE 0 END) AS null_registration_status,
    SUM(CASE WHEN registered_at IS NULL THEN 1 ELSE 0 END) AS null_registered_at,
    SUM(CASE WHEN legacy_id IS NULL THEN 1 ELSE 0 END) AS null_legacy_id
FROM workspace.staging.stg_dept_registration;

-- =====================================================
-- DUPLICATE AUDIT: SOURCE STAGING TABLES
-- =====================================================

SELECT 'registrar_student' AS table_name,
       COUNT(*) AS total_rows,
       COUNT(DISTINCT student_id) AS unique_ids
FROM workspace.staging.stg_registrar_student

UNION ALL

SELECT 'registrar_course',
       COUNT(*),
       COUNT(DISTINCT course_id)
FROM workspace.staging.stg_registrar_course

UNION ALL

SELECT 'registrar_section',
       COUNT(*),
       COUNT(DISTINCT section_id)
FROM workspace.staging.stg_registrar_section

UNION ALL

SELECT 'registrar_enrollment',
       COUNT(*),
       COUNT(DISTINCT enrollment_id)
FROM workspace.staging.stg_registrar_enrollment

UNION ALL

SELECT 'dept_learner',
       COUNT(*),
       COUNT(DISTINCT learner_id)
FROM workspace.staging.stg_dept_learner

UNION ALL

SELECT 'dept_class_offering',
       COUNT(*),
       COUNT(DISTINCT offering_id)
FROM workspace.staging.stg_dept_class_offering

UNION ALL

SELECT 'dept_registration',
       COUNT(*),
       COUNT(DISTINCT registration_id)
FROM workspace.staging.stg_dept_registration;

-- =====================================================
-- CROSS-SCHEMA STUDENT DUPLICATE CHECK
-- =====================================================

SELECT
    s.student_id,
    s.first_name,
    s.last_name,
    s.email,
    l.learner_id,
    l.first_name AS learner_first_name,
    l.last_name AS learner_last_name,
    l.email AS learner_email
FROM workspace.staging.stg_registrar_student s
INNER JOIN workspace.staging.stg_dept_learner l
    ON LOWER(TRIM(s.email)) = LOWER(TRIM(l.email))
    OR (
        LOWER(TRIM(s.first_name)) = LOWER(TRIM(l.first_name))
        AND LOWER(TRIM(s.last_name)) = LOWER(TRIM(l.last_name))
    );

    -- =====================================================
-- CROSS-SCHEMA COURSE RECONCILIATION CHECK
-- =====================================================

SELECT
    c.course_id,
    c.course_code,
    c.title AS registrar_title,
    o.offering_id,
    o.title AS department_title,
    c.credits AS registrar_credits,
    o.credits AS department_credits
FROM workspace.staging.stg_registrar_course c
INNER JOIN workspace.staging.stg_dept_class_offering o
    ON UPPER(TRIM(c.course_code)) = UPPER(TRIM(o.course_code))
ORDER BY c.course_code;

-- =====================================================
-- CROSS-SCHEMA SECTION RECONCILIATION CHECK
-- =====================================================

SELECT
    s.section_id,
    c.course_code,
    s.section_number AS registrar_section_number,
    s.semester AS registrar_semester,
    s.academic_year AS registrar_year,

    o.offering_id,
    o.section_number AS department_section_number,
    o.semester AS department_semester,
    o.academic_year AS department_year

FROM workspace.staging.stg_registrar_section s

INNER JOIN workspace.staging.stg_registrar_course c
    ON s.course_id = c.course_id

INNER JOIN workspace.staging.stg_dept_class_offering o
    ON UPPER(TRIM(c.course_code)) = UPPER(TRIM(o.course_code))
    AND TRIM(s.section_number) = TRIM(o.section_number)
    AND LOWER(TRIM(s.semester)) = LOWER(TRIM(o.semester))
    AND s.academic_year = o.academic_year

ORDER BY c.course_code, s.section_number;

-- =====================================================
-- CROSS-SCHEMA ENROLLMENT DUPLICATE CHECK
-- =====================================================

SELECT
    e.enrollment_id,
    e.student_id,
    e.section_id,
    e.enrollment_date,
    e.status AS registrar_status,

    r.registration_id,
    r.learner_id,
    r.offering_id,
    r.registered_at,
    r.registration_status AS department_status,
    r.legacy_id

FROM workspace.staging.stg_registrar_enrollment e

INNER JOIN workspace.staging.stg_dept_registration r
    ON e.student_id = r.learner_id
   AND e.section_id = r.offering_id

ORDER BY e.student_id, e.section_id;

-- =====================================================
-- ENROLLMENT RECONCILIATION VALIDATION
-- =====================================================

SELECT
    COUNT(*) AS matched_pairs,

    COUNT(DISTINCT e.enrollment_id)
        AS unique_registrar_enrollments,

    COUNT(DISTINCT r.registration_id)
        AS unique_department_registrations,

    SUM(
        CASE
            WHEN e.status <> r.registration_status THEN 1
            ELSE 0
        END
    ) AS status_mismatches,

    SUM(
        CASE
            WHEN e.enrollment_date <> CAST(r.registered_at AS DATE)
            THEN 1
            ELSE 0
        END
    ) AS date_mismatches

FROM workspace.staging.stg_registrar_enrollment e

INNER JOIN workspace.staging.stg_dept_registration r
    ON e.student_id = r.learner_id
   AND e.section_id = r.offering_id;

-- =====================================================
-- CLEAN STUDENT TABLE
-- Replace missing major with Undeclared
-- Exclude email, date_of_birth, and advisor_notes
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.clean_student AS

SELECT
    student_id,
    TRIM(first_name) AS first_name,
    TRIM(last_name) AS last_name,
    COALESCE(NULLIF(TRIM(major), ''), 'Undeclared') AS major

FROM workspace.staging.stg_registrar_student;

SELECT *
FROM workspace.silver.clean_student
ORDER BY student_id;

-- =====================================================
-- CLEAN DEPARTMENT LEARNER TABLE
-- Replace missing program with Undeclared
-- Exclude email and last_name
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.clean_learner AS

SELECT
    learner_id,
    TRIM(first_name) AS first_name,
    COALESCE(NULLIF(TRIM(program), ''), 'Undeclared') AS program

FROM workspace.staging.stg_dept_learner;

SELECT *
FROM workspace.silver.clean_learner
ORDER BY learner_id;

-- =====================================================
-- CLEAN REGISTRAR COURSE TABLE
-- Exclude unnecessary description and source course_id
-- Keep course_code as the business identifier
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.clean_course AS

SELECT
    TRIM(course_code) AS course_code,
    TRIM(title) AS course_title,
    credits

FROM workspace.staging.stg_registrar_course;

SELECT *
FROM workspace.silver.clean_course
ORDER BY course_code;

-- =====================================================
-- CLEAN DEPARTMENT CLASS OFFERINGS
-- Replace missing instructor names
-- Exclude description and offering_id
-- Keep course and section identifiers for reconciliation
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.clean_class_offering AS

SELECT
    TRIM(course_code) AS course_code,
    TRIM(title) AS course_title,
    credits,
    TRIM(section_number) AS section_number,
    TRIM(semester) AS semester,
    academic_year,
    COALESCE(NULLIF(TRIM(instructor_name), ''), 'Not Assigned') AS instructor_name,
    capacity

FROM workspace.staging.stg_dept_class_offering;

SELECT *
FROM workspace.silver.clean_class_offering
ORDER BY course_code, section_number;


-- =====================================================
-- CLEAN REGISTRAR SECTION TABLE
-- Exclude classroom and instructor_name
-- Retain section_id for enrollment reconciliation
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.clean_section AS

SELECT
    section_id,
    course_id,
    TRIM(section_number) AS section_number,
    TRIM(semester) AS semester,
    academic_year,
    capacity

FROM workspace.staging.stg_registrar_section;

SELECT *
FROM workspace.silver.clean_section
ORDER BY section_id;

-- =====================================================
-- CLEAN REGISTRAR ENROLLMENT TABLE
-- Exclude enrollment_id and grade
-- Retain student_id and section_id for reconciliation
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.clean_enrollment AS

SELECT
    student_id,
    section_id,
    enrollment_date,
    TRIM(status) AS enrollment_status

FROM workspace.staging.stg_registrar_enrollment;

SELECT *
FROM workspace.silver.clean_enrollment
ORDER BY student_id, section_id;

-- =====================================================
-- CLEAN DEPARTMENT REGISTRATION TABLE
-- Exclude registration_id and legacy_id
-- Retain learner_id and offering_id for reconciliation
-- Preserve registered_at for enrollment date matching
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.clean_registration AS

SELECT
    learner_id,
    offering_id,
    TRIM(registration_status) AS registration_status,
    registered_at

FROM workspace.staging.stg_dept_registration;

SELECT *
FROM workspace.silver.clean_registration
ORDER BY learner_id, offering_id;


SELECT 'Registrar Student' AS table_name,
       (SELECT COUNT(*) FROM workspace.staging.stg_registrar_student) AS before_cleaning,
       (SELECT COUNT(*) FROM workspace.silver.clean_student) AS after_cleaning

UNION ALL

SELECT 'Department Learner',
       (SELECT COUNT(*) FROM workspace.staging.stg_dept_learner),
       (SELECT COUNT(*) FROM workspace.silver.clean_learner)

UNION ALL

SELECT 'Registrar Course',
       (SELECT COUNT(*) FROM workspace.staging.stg_registrar_course),
       (SELECT COUNT(*) FROM workspace.silver.clean_course)

UNION ALL

SELECT 'Department Class Offering',
       (SELECT COUNT(*) FROM workspace.staging.stg_dept_class_offering),
       (SELECT COUNT(*) FROM workspace.silver.clean_class_offering)

UNION ALL

SELECT 'Registrar Section',
       (SELECT COUNT(*) FROM workspace.staging.stg_registrar_section),
       (SELECT COUNT(*) FROM workspace.silver.clean_section)

UNION ALL

SELECT 'Registrar Enrolment',
       (SELECT COUNT(*) FROM workspace.staging.stg_registrar_enrollment),
       (SELECT COUNT(*) FROM workspace.silver.clean_enrollment)

UNION ALL

SELECT 'Department Registration',
       (SELECT COUNT(*) FROM workspace.staging.stg_dept_registration),
       (SELECT COUNT(*) FROM workspace.silver.clean_registration);

-- =====================================================
-- FILE 04 COMPLETION SUMMARY
-- =====================================================
-- Seven cleaned tables created in workspace.silver.
--
-- NULL handling:
-- 1. Missing student major -> Undeclared
-- 2. Missing learner program -> Undeclared
-- 3. Missing instructor -> Not Assigned
-- 4. Original missing enrollment grades are preserved
--    in Bronze and Staging; grade is excluded from Silver.
-- 5. Missing registration dates remain NULL.
--
-- Column exclusions:
-- Registrar Student:
-- email, date_of_birth, advisor_notes
--
-- Department Office Learner:
-- email, last_name
--
-- Registrar Course:
-- description, course_id
--
-- Department Office Class Offering:
-- description, offering_id
--
-- Registrar Section:
-- classroom, instructor_name
--
-- Registrar Enrollment:
-- enrollment_id, grade
--
-- Department Office Registration:
-- registration_id, legacy_id
--
-- Key fields required for reconciliation are retained.
-- Instructor information is sourced from the Department
-- Office class offering table when creating merged_section.
--
-- All 112 source rows are retained across the seven
-- cleaned tables. No cross-schema duplicates have been
-- removed at this stage.
--
-- Original source records and excluded columns remain
-- preserved in Bronze and Staging.
-- =====================================================

-- =====================================================
-- 05_SCHEMA_RECONCILIATION
-- Purpose: Merge Registrar and Department Office data
-- into unified Silver tables
-- =====================================================


-- =====================================================
-- STEP 1: MERGE STUDENTS
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.merged_student AS

SELECT
    s.student_id,
    s.first_name,
    s.last_name,
    s.major,
    l.program AS department_program,
    'Registrar + Department Office' AS source_system

FROM workspace.silver.clean_student s

INNER JOIN workspace.silver.clean_learner l
    ON s.student_id = l.learner_id;

SELECT *
FROM workspace.silver.merged_student
ORDER BY student_id;


-- =====================================================
-- STEP 2: MERGE COURSES
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.merged_course AS

SELECT
    c.course_code,
    c.course_title,
    c.credits,
    o.course_title AS department_course_title,
    o.credits AS department_credits,
    'Registrar + Department Office' AS source_system

FROM workspace.silver.clean_course c

INNER JOIN (
    SELECT DISTINCT
        course_code,
        course_title,
        credits
    FROM workspace.silver.clean_class_offering
) o
    ON c.course_code = o.course_code;

SELECT *
FROM workspace.silver.merged_course
ORDER BY course_code;


-- =====================================================
-- STEP 3: MERGE SECTIONS
-- Use Department Office instructor information
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.merged_section AS

SELECT
    s.section_id,
    c.course_code,
    c.course_title,
    s.section_number,
    s.semester,
    s.academic_year,
    COALESCE(o.instructor_name, 'Not Assigned') AS instructor_name,
    s.capacity,
    'Registrar + Department Office' AS source_system

FROM workspace.silver.clean_section s

INNER JOIN workspace.staging.stg_registrar_course r
    ON s.course_id = r.course_id

INNER JOIN workspace.silver.merged_course c
    ON r.course_code = c.course_code

INNER JOIN workspace.silver.clean_class_offering o
    ON c.course_code = o.course_code
    AND s.section_number = o.section_number
    AND s.semester = o.semester
    AND s.academic_year = o.academic_year;

SELECT *
FROM workspace.silver.merged_section
ORDER BY course_code, section_number;


-- =====================================================
-- STEP 4: MERGE ENROLLMENTS AND REGISTRATIONS
-- Match records using student and section identifiers
-- Preserve all Registrar enrollment records
-- =====================================================

CREATE OR REPLACE TABLE workspace.silver.merged_enrollment AS

SELECT
    e.student_id,
    e.section_id,
    e.enrollment_date,
    e.enrollment_status,

    COALESCE(
        r.registered_at,
        CAST(e.enrollment_date AS TIMESTAMP)
    ) AS registered_at,

    'Registrar + Department Office' AS source_system

FROM workspace.silver.clean_enrollment e

LEFT JOIN workspace.silver.clean_registration r
    ON e.student_id = r.learner_id
    AND e.section_id = r.offering_id;

SELECT *
FROM workspace.silver.merged_enrollment
ORDER BY student_id, section_id;


-- =====================================================
-- STEP 5: ENROLLMENT MERGE VALIDATION
-- =====================================================

SELECT
    COUNT(*) AS total_records,

    COUNT(DISTINCT CONCAT(
        CAST(student_id AS STRING),
        '-',
        CAST(section_id AS STRING)
    )) AS unique_student_section_pairs,

    COUNT(DISTINCT student_id) AS unique_students,

    COUNT(DISTINCT section_id) AS unique_sections,

    SUM(
        CASE
            WHEN registered_at IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS records_with_timestamp

FROM workspace.silver.merged_enrollment;


-- =====================================================
-- FILE 05 COMPLETION SUMMARY
-- =====================================================

-- Four unified Silver tables created:
-- 1. merged_student
-- 2. merged_course
-- 3. merged_section
-- 4. merged_enrollment
--
-- Student records are matched using student_id
-- and learner_id.
--
-- Courses are matched using course_code.
--
-- Sections are matched using course_code,
-- section_number, semester, and academic_year.
--
-- Instructor information is sourced from
-- Department Office class offerings.
--
-- Enrollments and registrations are matched using
-- student_id/learner_id and section_id/offering_id.
--
-- Registrar enrollment records are preserved using
-- LEFT JOIN.
--
-- Missing registration timestamps are replaced with
-- the corresponding Registrar enrollment date.
--
-- Original source data remains preserved in Bronze
-- and Staging.
--
-- =====================================================
-- END OF FILE 05
-- =====================================================


-- =====================================================
-- 06_DATA_WAREHOUSE
-- STEP 1: CREATE DIM_STUDENT
-- =====================================================

CREATE OR REPLACE TABLE workspace.gold.dim_student AS

SELECT
    ROW_NUMBER() OVER (ORDER BY student_id) AS student_key,
    student_id,
    first_name,
    last_name,
    major,
    department_program,
    source_system

FROM workspace.silver.merged_student;

SELECT *
FROM workspace.gold.dim_student
ORDER BY student_key;

-- =====================================================
-- STEP 2: CREATE DIM_COURSE
-- =====================================================

CREATE OR REPLACE TABLE workspace.gold.dim_course AS

SELECT
    ROW_NUMBER() OVER (ORDER BY course_code) AS course_key,
    course_code,
    course_title,
    credits,
    source_system

FROM workspace.silver.merged_course;

SELECT *
FROM workspace.gold.dim_course
ORDER BY course_key;

-- =====================================================
-- STEP 3: CREATE DIM_SECTION
-- =====================================================

CREATE OR REPLACE TABLE workspace.gold.dim_section AS

SELECT
    ROW_NUMBER() OVER (
        ORDER BY course_code, academic_year, semester, section_number
    ) AS section_key,

    section_id,
    course_code,
    course_title,
    section_number,
    semester,
    academic_year,
    instructor_name,
    capacity,
    source_system

FROM workspace.silver.merged_section;

SELECT *
FROM workspace.gold.dim_section
ORDER BY section_key;

-- =====================================================
-- STEP 4: CREATE DIM_DATE
-- Calendar dates for 2026 and 2027
-- =====================================================

CREATE OR REPLACE TABLE workspace.gold.dim_date AS

WITH calendar AS (
    SELECT EXPLODE(
        SEQUENCE(
            DATE '2026-01-01',
            DATE '2027-12-31',
            INTERVAL 1 DAY
        )
    ) AS full_date
)

SELECT
    CAST(DATE_FORMAT(full_date, 'yyyyMMdd') AS INT) AS date_key,
    full_date,
    DAY(full_date) AS day_number,
    MONTH(full_date) AS month_number,
    DATE_FORMAT(full_date, 'MMMM') AS month_name,
    QUARTER(full_date) AS quarter_number,
    YEAR(full_date) AS year_number,
    DATE_FORMAT(full_date, 'EEEE') AS day_name

FROM calendar;

SELECT
    COUNT(*) AS total_dates,
    MIN(full_date) AS first_date,
    MAX(full_date) AS last_date
FROM workspace.gold.dim_date;

-- =====================================================
-- STEP 5: CREATE DIM_SOURCE_SYSTEM
-- =====================================================

CREATE OR REPLACE TABLE workspace.gold.dim_source_system AS

SELECT
    ROW_NUMBER() OVER (ORDER BY source_system) AS source_system_key,
    source_system

FROM (
    SELECT 'Registrar' AS source_system
    UNION
    SELECT 'Department Office' AS source_system
    UNION
    SELECT 'Registrar + Department Office' AS source_system
) sources;

SELECT *
FROM workspace.gold.dim_source_system
ORDER BY source_system_key;

-- =====================================================
-- STEP 6: CREATE FACT_ENROLLMENT
-- Connect enrollment records to dimension tables
-- =====================================================

CREATE OR REPLACE TABLE workspace.gold.fact_enrollment AS

SELECT
    ds.student_key,
    dc.course_key,
    dsec.section_key,
    dd.date_key,
    dss.source_system_key,

    e.enrollment_status,
    1 AS enrollment_count

FROM workspace.silver.merged_enrollment e

INNER JOIN workspace.gold.dim_student ds
    ON e.student_id = ds.student_id

INNER JOIN workspace.gold.dim_section dsec
    ON e.section_id = dsec.section_id

INNER JOIN workspace.gold.dim_course dc
    ON dsec.course_code = dc.course_code

INNER JOIN workspace.gold.dim_date dd
    ON e.enrollment_date = dd.full_date

INNER JOIN workspace.gold.dim_source_system dss
    ON e.source_system = dss.source_system;


-- =====================================================
-- STEP 7: FACT TABLE VALIDATION
-- =====================================================

SELECT
    COUNT(*) AS total_fact_records,
    COUNT(DISTINCT student_key) AS unique_students,
    COUNT(DISTINCT course_key) AS unique_courses,
    COUNT(DISTINCT section_key) AS unique_sections,
    COUNT(DISTINCT date_key) AS unique_dates,
    COUNT(DISTINCT source_system_key) AS unique_source_systems,
    SUM(enrollment_count) AS total_enrollments

FROM workspace.gold.fact_enrollment;


-- =====================================================
-- STEP 8: CHECK MISSING DIMENSION KEYS
-- =====================================================

SELECT
    COUNT(*) AS total_records,

    SUM(CASE WHEN student_key IS NULL THEN 1 ELSE 0 END)
        AS missing_student_keys,

    SUM(CASE WHEN course_key IS NULL THEN 1 ELSE 0 END)
        AS missing_course_keys,

    SUM(CASE WHEN section_key IS NULL THEN 1 ELSE 0 END)
        AS missing_section_keys,

    SUM(CASE WHEN date_key IS NULL THEN 1 ELSE 0 END)
        AS missing_date_keys,

    SUM(CASE WHEN source_system_key IS NULL THEN 1 ELSE 0 END)
        AS missing_source_keys

FROM workspace.gold.fact_enrollment;

-- =====================================================
-- 07_VALIDATION_AND_ANALYTICAL_QUERIES
-- Purpose: Validate pipeline records, verify warehouse
-- tables, and perform analytical queries
-- =====================================================


-- =====================================================
-- STEP 1: BRONZE AND STAGING RECORD COUNT VALIDATION
-- =====================================================

SELECT
    'Bronze' AS data_layer,

    (SELECT COUNT(*) FROM workspace.bronze.student)
  + (SELECT COUNT(*) FROM workspace.bronze.registrar_course)
  + (SELECT COUNT(*) FROM workspace.bronze.registrar_section)
  + (SELECT COUNT(*) FROM workspace.bronze.registrar_enrollment)
  + (SELECT COUNT(*) FROM workspace.bronze.dept_office_learner)
  + (SELECT COUNT(*) FROM workspace.bronze.dept_office_class_offering)
  + (SELECT COUNT(*) FROM workspace.bronze.dept_office_registration)

    AS total_records

UNION ALL

SELECT
    'Staging',

    (SELECT COUNT(*) FROM workspace.staging.stg_registrar_student)
  + (SELECT COUNT(*) FROM workspace.staging.stg_registrar_course)
  + (SELECT COUNT(*) FROM workspace.staging.stg_registrar_section)
  + (SELECT COUNT(*) FROM workspace.staging.stg_registrar_enrollment)
  + (SELECT COUNT(*) FROM workspace.staging.stg_dept_learner)
  + (SELECT COUNT(*) FROM workspace.staging.stg_dept_class_offering)
  + (SELECT COUNT(*) FROM workspace.staging.stg_dept_registration);


-- =====================================================
-- STEP 2: MERGED SILVER TABLE RECORD COUNTS
-- =====================================================

SELECT
    'Merged Students' AS table_name,
    COUNT(*) AS total_records
FROM workspace.silver.merged_student

UNION ALL

SELECT
    'Merged Courses',
    COUNT(*)
FROM workspace.silver.merged_course

UNION ALL

SELECT
    'Merged Sections',
    COUNT(*)
FROM workspace.silver.merged_section

UNION ALL

SELECT
    'Merged Enrollments',
    COUNT(*)
FROM workspace.silver.merged_enrollment;


-- =====================================================
-- STEP 3: MERGED TABLE UNIQUENESS VALIDATION
-- =====================================================

SELECT
    'Students' AS table_name,
    COUNT(*) AS total_records,
    COUNT(DISTINCT student_id) AS unique_records
FROM workspace.silver.merged_student

UNION ALL

SELECT
    'Courses',
    COUNT(*),
    COUNT(DISTINCT course_code)
FROM workspace.silver.merged_course

UNION ALL

SELECT
    'Sections',
    COUNT(*),
    COUNT(DISTINCT section_id)
FROM workspace.silver.merged_section

UNION ALL

SELECT
    'Enrollments',
    COUNT(*),
    COUNT(DISTINCT CONCAT(
        CAST(student_id AS STRING),
        '-',
        CAST(section_id AS STRING)
    ))
FROM workspace.silver.merged_enrollment;


-- =====================================================
-- STEP 4: NULL REPLACEMENT VALIDATION
-- Verify replacement values in cleaned Silver tables
-- =====================================================

SELECT
    'Student Major' AS checked_field,
    COUNT(*) AS replacement_count
FROM workspace.silver.clean_student
WHERE major = 'Undeclared'

UNION ALL

SELECT
    'Learner Program',
    COUNT(*)
FROM workspace.silver.clean_learner
WHERE program = 'Undeclared'

UNION ALL

SELECT
    'Class Offering Instructor',
    COUNT(*)
FROM workspace.silver.clean_class_offering
WHERE instructor_name = 'Not Assigned'

UNION ALL

SELECT
    'Registrar Section Instructor',
    COUNT(*)
FROM workspace.silver.clean_section
WHERE instructor_name = 'Not Assigned'

UNION ALL

SELECT
    'Merged Section Instructor',
    COUNT(*)
FROM workspace.silver.merged_section
WHERE instructor_name = 'Not Assigned';


-- =====================================================
-- STEP 5: GOLD DATA WAREHOUSE TABLE VALIDATION
-- =====================================================

SELECT
    'dim_student' AS table_name,
    COUNT(*) AS total_records
FROM workspace.gold.dim_student

UNION ALL

SELECT
    'dim_course',
    COUNT(*)
FROM workspace.gold.dim_course

UNION ALL

SELECT
    'dim_section',
    COUNT(*)
FROM workspace.gold.dim_section

UNION ALL

SELECT
    'dim_date',
    COUNT(*)
FROM workspace.gold.dim_date

UNION ALL

SELECT
    'dim_source_system',
    COUNT(*)
FROM workspace.gold.dim_source_system

UNION ALL

SELECT
    'fact_enrollment',
    COUNT(*)
FROM workspace.gold.fact_enrollment;


-- =====================================================
-- STEP 6: ANALYTICAL QUERY 1
-- Enrollment Distribution by Course
-- =====================================================

SELECT
    c.course_code,
    c.course_title,
    COUNT(f.course_key) AS total_enrollments

FROM workspace.gold.dim_course c

LEFT JOIN workspace.gold.fact_enrollment f
    ON c.course_key = f.course_key

GROUP BY
    c.course_code,
    c.course_title

ORDER BY total_enrollments DESC;


-- =====================================================
-- STEP 7: ANALYTICAL QUERY 2
-- Enrollment Distribution by Student Major
-- =====================================================

SELECT
    s.major,
    COUNT(f.student_key) AS total_enrollments,
    COUNT(DISTINCT s.student_key) AS total_students

FROM workspace.gold.dim_student s

LEFT JOIN workspace.gold.fact_enrollment f
    ON s.student_key = f.student_key

GROUP BY s.major

ORDER BY total_enrollments DESC;


-- =====================================================
-- STEP 8: ANALYTICAL QUERY 3
-- Enrollment Distribution by Status
-- =====================================================

SELECT
    enrollment_status,
    COUNT(*) AS total_enrollments,

    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage

FROM workspace.gold.fact_enrollment

GROUP BY enrollment_status

ORDER BY total_enrollments DESC;


-- =====================================================
-- STEP 9: PIPELINE REFRESH STRATEGY
-- =====================================================

-- The data pipeline uses a full refresh approach.
--
-- When new records are added or existing records are
-- updated in the Supabase PostgreSQL source:
--
-- 1. Run 02_BRONZE_EXTRACTION.sql to refresh Bronze
--    tables from the source database.
--
-- 2. Run 03_STAGING_PREPARATION.sql to refresh staging.
--
-- 3. Run 04_DATA_CLEANING_AND_NULL_HANDLING.sql to
--    clean data and handle missing values.
--
-- 4. Run 05_SCHEMA_RECONCILIATION.sql to match and
--    merge records from both source schemas.
--
-- 5. Run 06_DATA_WAREHOUSE.sql to rebuild dimensions
--    and the enrollment fact table.
--
-- 6. Run 07_VALIDATION_AND_ANALYTICAL_QUERIES.sql
--    to verify the updated warehouse and run analysis.
--
-- CREATE OR REPLACE TABLE is used to replace previous
-- table contents during each full refresh.
--
-- This project currently uses a manual refresh process.
-- Automatic scheduling has not been configured.


-- =====================================================
-- STEP 10: SOURCE COLUMN EXCLUSIONS AND JUSTIFICATIONS
-- =====================================================

-- REGISTRAR SCHEMA
--
-- 1. registrar.student
--    email: Excluded because it is not required for
--           warehouse enrollment analysis.
--
--    date_of_birth: Excluded because age and demographic
--                   analysis are outside the project scope.
--
--    advisor_notes: Excluded because descriptive notes
--                   are not required for analytics.
--
--
-- 2. registrar.course
--    course_id: Excluded from clean_course because
--               course_code is used as the business identifier.
--
--    description: Excluded because course_title is
--                 sufficient for reporting.
--
--
-- 3. registrar.section
--    classroom: Excluded because classroom-level analysis
--               is outside the project scope.
--
--    instructor_name: Retained in clean_section and
--                     missing values are replaced with
--                     'Not Assigned'. The merged_section
--                     uses instructor details from
--                     Department Office.
--
--
-- 4. registrar.enrollment
--    enrollment_id: Excluded because student_id and
--                   section_id identify enrollment records.
--
--    grade: Excluded because the analytical focus is
--           enrollment activity and status.
--
--
-- DEPARTMENT OFFICE SCHEMA
--
-- 5. dept_office.learner
--    email: Excluded because it is not required for
--           warehouse enrollment analysis.
--
--    last_name: Excluded because the merged student
--               record uses last_name from Registrar.
--
--
-- 6. dept_office.class_offering
--    offering_id: Excluded after matching offerings
--                 to Registrar sections.
--
--    description: Excluded because course_title is
--                 sufficient for reporting.
--
--
-- 7. dept_office.registration
--    registration_id: Excluded after reconciliation
--                     with Registrar enrollment records.
--
--    legacy_id: Excluded because legacy metadata is
--               not required for analytical reporting.
--
--
-- IMPORTANT:
--
-- student_id and section_id are retained in Silver
-- for enrollment reconciliation and later mapped
-- to warehouse dimension keys.
--
-- course_id is retained in clean_section temporarily
-- to identify the corresponding course during merging.
--
-- registered_at is retained because it provides
-- registration timestamp information.
--
-- Original source tables remain unchanged in Supabase.
-- Original source records and excluded columns remain
-- preserved in Bronze and Staging.
--
-- =====================================================
-- END OF FILE 07
-- =====================================================`

