-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 1
-- Question No : 1.1
-- Title       : University Database Blueprint
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q11 CASCADE;
CREATE SCHEMA q11;
SET search_path TO q11;

/*
# Q1.1 University Database Blueprint

## Users
| User | Responsibilities | Data required |
|---|---|---|
| Administrator (DBA/office) | Manage accounts, departments, courses, backup, security | All data |
| Faculty | View class lists, enter grades | Course, enrolled students, grades |
| Student | View profile, enrol, check results | Own profile, courses, grades |
| Examination cell | Verify eligibility, publish results | Enrollment, semester, grades |

## Three-schema architecture
```mermaid
flowchart TB
  subgraph External
    A[Admin view]; F[Faculty view]; S[Student view]; E[Exam cell view]
  end
  C[Conceptual level: Student, Department, Course, Enrollment]
  I[Internal level: files, pages, B-tree indexes]
  A --> C
  F --> C
  S --> C
  E --> C
  C --> I
```

## Logical schema
- Department(**dept_id**, dept_name)
- Student(**student_id**, name, email, dept_id → Department)
- Course(**course_id**, title, credits, dept_id → Department)
- Enrollment(**student_id**, **course_id**, **semester**, grade)

## Data independence
- **Logical:** the conceptual schema can change without changing user views. Example: adding `phone` to Student does not affect the faculty view.
- **Physical:** storage can change without changing the logical schema or queries. Example: adding an index on `student.dept_id` or moving data to another disk.
*/

-- LOGICAL (conceptual) SCHEMA
CREATE TABLE department (
  dept_id   INT PRIMARY KEY,
  dept_name VARCHAR(60) NOT NULL UNIQUE
);
CREATE TABLE student (
  student_id INT PRIMARY KEY,
  name       VARCHAR(60) NOT NULL,
  email      VARCHAR(80) NOT NULL UNIQUE,
  dept_id    INT NOT NULL REFERENCES department
);
CREATE TABLE course (
  course_id VARCHAR(8) PRIMARY KEY,
  title     VARCHAR(80) NOT NULL,
  credits   INT NOT NULL CHECK (credits BETWEEN 1 AND 6),
  dept_id   INT NOT NULL REFERENCES department
);
CREATE TABLE enrollment (
  student_id INT REFERENCES student,
  course_id  VARCHAR(8) REFERENCES course,
  semester   INT CHECK (semester BETWEEN 1 AND 8),
  grade      CHAR(2),
  PRIMARY KEY (student_id, course_id, semester)
);

INSERT INTO department VALUES (1,'Computer Science'),(2,'Mathematics');
INSERT INTO student VALUES (101,'Aman Verma','aman@uni.edu',1),(102,'Neha Sahu','neha@uni.edu',2);
INSERT INTO course VALUES ('CS201','DBMS',4,1),('MA101','Discrete Maths',3,2);
INSERT INTO enrollment VALUES (101,'CS201',3,'A'),(101,'MA101',3,'B'),(102,'MA101',3,'A');

-- EXTERNAL SCHEMA: a separate view for each kind of user
CREATE VIEW student_view AS
  SELECT s.student_id, s.name, c.title, e.semester, e.grade
  FROM student s JOIN enrollment e USING (student_id) JOIN course c USING (course_id);
CREATE VIEW faculty_view AS
  SELECT course_id, student_id, name FROM enrollment JOIN student USING (student_id);

SELECT * FROM student_view ORDER BY student_id, title;

-- LOGICAL DATA INDEPENDENCE: add a column, existing views keep working
ALTER TABLE student ADD COLUMN phone VARCHAR(15);
SELECT * FROM faculty_view ORDER BY course_id, student_id;

-- PHYSICAL DATA INDEPENDENCE: add an index, the query does not change
SELECT name FROM student WHERE dept_id = 1;
CREATE INDEX idx_student_dept ON student(dept_id);
SELECT name FROM student WHERE dept_id = 1;
