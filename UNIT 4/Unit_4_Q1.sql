-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 4
-- Question No : 4.1
-- Title       : Functional Dependency and Candidate-Key Analyzer
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q41 CASCADE;
CREATE SCHEMA q41;
SET search_path TO q41;

/*
# Q4.1 Functional Dependencies and Keys

Assumptions: each student belongs to one department; each course is taught by one faculty member; a student gets one grade per course.

## FDs
1. Student_ID → Student_Name, Dept_ID
2. Dept_ID → Dept_Name
3. Course_ID → Course_Name, Faculty_ID
4. Faculty_ID → Faculty_Name
5. Student_ID, Course_ID → Grade

## Closures
- {Student_ID}+ = {Student_ID, Student_Name, Dept_ID, Dept_Name}
- {Course_ID}+ = {Course_ID, Course_Name, Faculty_ID, Faculty_Name}
- {Student_ID, Course_ID}+ : start with both; FD1 adds Student_Name, Dept_ID; FD2 adds Dept_Name; FD3 adds Course_Name, Faculty_ID; FD4 adds Faculty_Name; FD5 adds Grade. All 9 attributes.

## Keys
- **Candidate key:** {Student_ID, Course_ID}. Neither attribute alone determines everything. Both never appear on any right side, so every key must contain them.
- **Primary key:** the same, as it is the only candidate key.
- **Super key:** any superset of it (2^7 = 128 in total).

## Problem dependencies
- **Partial:** FD1 and FD3 (they depend on part of the key).
- **Transitive:** Student_ID → Dept_ID → Dept_Name, and Course_ID → Faculty_ID → Faculty_Name.
*/

CREATE TABLE fd (lhs TEXT[], rhs TEXT[]);
INSERT INTO fd VALUES
 ('{student_id}','{student_name,dept_id}'),
 ('{dept_id}','{dept_name}'),
 ('{course_id}','{course_name,faculty_id}'),
 ('{faculty_id}','{faculty_name}'),
 ('{student_id,course_id}','{grade}');

-- Attribute closure X+
CREATE FUNCTION closure(x TEXT[]) RETURNS TEXT[] LANGUAGE plpgsql SET search_path = q41 AS $$
DECLARE result TEXT[] := x; f RECORD; changed BOOLEAN := TRUE;
BEGIN
  WHILE changed LOOP
    changed := FALSE;
    FOR f IN SELECT * FROM fd LOOP
      IF f.lhs <@ result AND NOT f.rhs <@ result THEN
        result := result || f.rhs; changed := TRUE;
      END IF;
    END LOOP;
  END LOOP;
  RETURN ARRAY(SELECT DISTINCT a FROM unnest(result) a ORDER BY a);
END $$;

SELECT closure('{student_id}')  AS student_closure;
SELECT closure('{course_id}')   AS course_closure;
SELECT closure('{dept_id}')     AS dept_closure;
SELECT closure('{faculty_id}')  AS faculty_closure;
SELECT closure('{student_id,course_id}') AS student_course_closure;

-- Find all candidate keys by testing every subset of the 9 attributes
CREATE VIEW super_key AS
WITH RECURSIVE attr(a,n) AS (
  SELECT * FROM unnest('{student_id,student_name,dept_id,dept_name,course_id,course_name,faculty_id,faculty_name,grade}'::TEXT[]) WITH ORDINALITY),
sub(s,last) AS (
  SELECT ARRAY[a], n FROM attr
  UNION ALL SELECT sub.s || attr.a, attr.n FROM sub JOIN attr ON attr.n > sub.last)
SELECT s FROM sub WHERE cardinality(closure(s)) = 9;

SELECT count(*) AS number_of_super_keys FROM super_key;
SELECT s AS candidate_key FROM super_key k
WHERE NOT EXISTS (SELECT 1 FROM super_key m WHERE m.s <@ k.s AND m.s <> k.s);
