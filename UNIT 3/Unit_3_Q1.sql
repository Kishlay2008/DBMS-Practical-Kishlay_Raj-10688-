-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 3
-- Question No : 3.1
-- Title       : Academic Records: DDL, DML and Constraints
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q31 CASCADE;
CREATE SCHEMA q31;
SET search_path TO q31;

CREATE TABLE department (dept_id INT PRIMARY KEY, dept_name VARCHAR(50) NOT NULL UNIQUE);
CREATE TABLE student (
  student_id INT PRIMARY KEY,
  name  VARCHAR(50) NOT NULL,
  email VARCHAR(60) NOT NULL UNIQUE,
  age   INT CHECK (age >= 16),
  dept_id INT NOT NULL REFERENCES department
);
CREATE TABLE faculty (faculty_id INT PRIMARY KEY, name VARCHAR(50) NOT NULL,
  salary NUMERIC(10,2) CHECK (salary > 0), dept_id INT NOT NULL REFERENCES department);
CREATE TABLE course (course_id VARCHAR(8) PRIMARY KEY, title VARCHAR(50) NOT NULL UNIQUE,
  credits INT NOT NULL CHECK (credits BETWEEN 1 AND 6),
  dept_id INT NOT NULL REFERENCES department, faculty_id INT REFERENCES faculty);
CREATE TABLE enrollment (
  student_id INT REFERENCES student ON DELETE CASCADE,
  course_id  VARCHAR(8) REFERENCES course,
  marks INT CHECK (marks BETWEEN 0 AND 100),
  PRIMARY KEY (student_id, course_id));

INSERT INTO department VALUES (1,'CSE'),(2,'ECE'),(3,'Mathematics');
INSERT INTO student VALUES
 (1,'Aman','aman@u.edu',19,1),(2,'Neha','neha@u.edu',20,1),(3,'Ravi','ravi@u.edu',19,2),(4,'Priya','priya@u.edu',21,2),
 (5,'Kabir','kabir@u.edu',20,3),(6,'Sneha','sneha@u.edu',18,3),(7,'Arjun','arjun@u.edu',22,1),(8,'Meera','meera@u.edu',19,2);
INSERT INTO faculty VALUES (1,'Dr. Sharma',90000,1),(2,'Dr. Iyer',85000,2),(3,'Dr. Khan',80000,3),(4,'Dr. Das',75000,1);
INSERT INTO course VALUES ('CS101','Programming',4,1,4),('CS201','DBMS',4,1,1),('EC101','Electronics',3,2,2),
 ('EC201','Signals',3,2,2),('MA101','Calculus',4,3,3),('MA201','Statistics',3,3,3);
INSERT INTO enrollment VALUES (1,'CS101',78),(1,'CS201',88),(2,'CS201',92),(2,'MA101',81),(3,'EC101',67),(3,'EC201',72),
 (4,'EC101',85),(5,'MA101',90),(5,'MA201',76),(6,'MA201',69),(7,'CS101',55),(8,'EC201',80);

-- ALTER
ALTER TABLE student ADD COLUMN phone VARCHAR(15);
ALTER TABLE faculty ALTER COLUMN name TYPE VARCHAR(80);
ALTER TABLE course ADD CONSTRAINT chk_code CHECK (course_id ~ '^[A-Z]{2}[0-9]{3}$');

-- UPDATE
UPDATE student SET phone = '9000000001' WHERE student_id = 1;
UPDATE faculty SET salary = salary * 1.10 WHERE dept_id = 1;
UPDATE enrollment SET marks = marks + 5 WHERE marks < 60;

-- Safe DELETE inside a transaction (check before and after)
BEGIN;
SELECT * FROM enrollment WHERE student_id = 8;
DELETE FROM student WHERE student_id = 8;
SELECT count(*) AS remaining_rows FROM enrollment WHERE student_id = 8;
COMMIT;

-- DROP demonstration
CREATE TABLE temp_notice (id INT, msg TEXT);
DROP TABLE temp_notice;

-- Constraint violations (each must raise an ERROR)
INSERT INTO student(student_id,name,email,age,dept_id) VALUES (9,'Dup','aman@u.edu',20,1);
INSERT INTO student(student_id,name,email,age,dept_id) VALUES (10,NULL,'n@u.edu',20,1);
INSERT INTO student(student_id,name,email,age,dept_id) VALUES (11,'Young','y@u.edu',12,1);
INSERT INTO enrollment VALUES (1,'XX999',50);
DELETE FROM department WHERE dept_id = 1;

SELECT * FROM student ORDER BY student_id;
SELECT * FROM faculty ORDER BY faculty_id;
SELECT * FROM enrollment ORDER BY student_id, course_id;
