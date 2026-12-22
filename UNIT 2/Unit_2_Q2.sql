-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 2
-- Question No : 2.2
-- Title       : Relational Model, Keys and Integrity Constraints
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q22 CASCADE;
CREATE SCHEMA q22;
SET search_path TO q22;

/*
# Q2.2 Keys and Integrity Constraints

| Relation | Candidate keys | Primary key | Foreign keys |
|---|---|---|---|
| Student | student_id, roll_no, email | student_id | none |
| Subject | subject_id, code | subject_id | none |
| Exam | exam_id, (subject_id, exam_date) | exam_id | subject_id |
| Question | question_id, (exam_id, q_no) | question_id | exam_id |
| Student_Response | (student_id, question_id) | same | student_id, question_id |

- **Domain integrity:** values must come from a valid set (marks 0 to 100, options A to D).
- **Entity integrity:** a primary key is unique and not NULL.
- **Referential integrity:** a foreign key must match an existing row, and a referenced row cannot be deleted.

The script runs six invalid operations. The error messages in `outputs/` show why each is rejected.
*/

CREATE DOMAIN marks_t AS INT CHECK (VALUE BETWEEN 0 AND 100);   -- domain constraint
CREATE TABLE student (
  student_id INT PRIMARY KEY,
  roll_no VARCHAR(15) NOT NULL UNIQUE,
  email   VARCHAR(60) NOT NULL UNIQUE,
  name    VARCHAR(50) NOT NULL
);
CREATE TABLE subject (subject_id INT PRIMARY KEY, code VARCHAR(10) NOT NULL UNIQUE, title VARCHAR(50) NOT NULL);
CREATE TABLE exam (
  exam_id INT PRIMARY KEY,
  subject_id INT NOT NULL REFERENCES subject,
  exam_date DATE NOT NULL,
  max_marks marks_t NOT NULL,
  UNIQUE (subject_id, exam_date)
);
CREATE TABLE question (
  question_id INT PRIMARY KEY,
  exam_id INT NOT NULL REFERENCES exam,
  q_no INT NOT NULL CHECK (q_no > 0),
  q_text TEXT NOT NULL,
  correct_option CHAR(1) NOT NULL CHECK (correct_option IN ('A','B','C','D')),
  marks marks_t NOT NULL,
  UNIQUE (exam_id, q_no)
);
CREATE TABLE student_response (
  student_id INT REFERENCES student,
  question_id INT REFERENCES question,
  chosen_option CHAR(1) CHECK (chosen_option IN ('A','B','C','D')),
  PRIMARY KEY (student_id, question_id)
);

INSERT INTO student VALUES (1,'R001','aman@x.com','Aman'),(2,'R002','neha@x.com','Neha');
INSERT INTO subject VALUES (1,'CS201','DBMS');
INSERT INTO exam VALUES (1,1,'2026-11-20',100);
INSERT INTO question VALUES (1,1,1,'Which key uniquely identifies a row?','A',5),(2,1,2,'Which SQL command removes a table?','C',5);
INSERT INTO student_response VALUES (1,1,'A'),(1,2,'C'),(2,1,'B');

-- INVALID OPERATIONS (each one must raise an ERROR)
-- 1. Entity integrity: NULL primary key
INSERT INTO student VALUES (NULL,'R003','z@x.com','Zed');
-- 2. Entity integrity: duplicate primary key
INSERT INTO student VALUES (1,'R004','y@x.com','Yash');
-- 3. Referential integrity: question 99 does not exist
INSERT INTO student_response VALUES (1,99,'A');
-- 4. Domain constraint: marks above 100
UPDATE question SET marks = 150 WHERE question_id = 1;
-- 5. Domain constraint: option E
UPDATE student_response SET chosen_option = 'E' WHERE student_id = 2;
-- 6. Referential integrity: exam still has questions
DELETE FROM exam WHERE exam_id = 1;

SELECT s.name, sum(CASE WHEN r.chosen_option = q.correct_option THEN q.marks ELSE 0 END) AS score
FROM student s JOIN student_response r USING (student_id) JOIN question q USING (question_id)
GROUP BY s.name ORDER BY s.name;
