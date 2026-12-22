-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 2
-- Question No : 2.1
-- Title       : ER Model for a Campus Placement System
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q21 CASCADE;
CREATE SCHEMA q21;
SET search_path TO q21;

/*
# Q2.1 Campus Placement ER Model

```mermaid
erDiagram
  DEPARTMENT ||--o{ STUDENT : has
  STUDENT ||--o{ STUDENT_SKILL : "has (multivalued)"
  STUDENT ||--o{ APPLICATION : submits
  JOB ||--o{ APPLICATION : receives
  COMPANY ||--o{ JOB : offers
  APPLICATION ||--o{ INTERVIEW : "goes through"
  DEPARTMENT { int dept_id PK
    string dept_name }
  STUDENT { int student_id PK
    string first_name
    string last_name
    date dob
    float cgpa
    int dept_id FK }
  STUDENT_SKILL { int student_id PK, FK
    string skill PK }
  COMPANY { int company_id PK
    string name
    string city }
  JOB { int job_id PK
    int company_id FK
    string title
    float package_lpa
    float min_cgpa }
  APPLICATION { int app_id PK
    int student_id FK
    int job_id FK
    date applied_on
    string status }
  INTERVIEW { int app_id PK, FK
    int round_no PK
    date interview_date
    string result }
```

- **Key attributes:** the PK of each entity.
- **Composite:** student name (first_name, last_name).
- **Multivalued:** skills (separate table).
- **Derived:** age (computed from dob).
- **Participation:** total for Student in Department, Job in Company, Application in Student and Job, Interview in Application. Partial on the other side (a student may have no application).
- **M:N resolution:** Student and Job are linked through the associative entity Application.
- **Weak entity:** Interview, identified by (app_id, round_no).
*/

CREATE TABLE department (dept_id INT PRIMARY KEY, dept_name VARCHAR(50) NOT NULL UNIQUE);
CREATE TABLE student (               -- key: student_id
  student_id INT PRIMARY KEY,
  first_name VARCHAR(30) NOT NULL,   -- composite attribute "name"
  last_name  VARCHAR(30) NOT NULL,
  dob  DATE NOT NULL,                -- age is derived from dob
  cgpa NUMERIC(4,2) CHECK (cgpa BETWEEN 0 AND 10),
  dept_id INT NOT NULL REFERENCES department
);
CREATE TABLE student_skill (         -- multivalued attribute
  student_id INT REFERENCES student ON DELETE CASCADE,
  skill VARCHAR(30),
  PRIMARY KEY (student_id, skill)
);
CREATE TABLE company (company_id INT PRIMARY KEY, name VARCHAR(50) NOT NULL UNIQUE, city VARCHAR(30));
CREATE TABLE job (
  job_id INT PRIMARY KEY,
  company_id INT NOT NULL REFERENCES company,
  title VARCHAR(50) NOT NULL,
  package_lpa NUMERIC(5,2) CHECK (package_lpa > 0),
  min_cgpa NUMERIC(4,2)
);
CREATE TABLE application (           -- associative entity: student M:N job
  app_id INT PRIMARY KEY,
  student_id INT NOT NULL REFERENCES student,
  job_id INT NOT NULL REFERENCES job,
  applied_on DATE NOT NULL,
  status VARCHAR(12) CHECK (status IN ('Applied','Shortlisted','Selected','Rejected')),
  UNIQUE (student_id, job_id)
);
CREATE TABLE interview (
  app_id INT REFERENCES application ON DELETE CASCADE,
  round_no INT CHECK (round_no > 0),
  interview_date DATE NOT NULL,
  result VARCHAR(8) CHECK (result IN ('Pass','Fail','Pending')),
  PRIMARY KEY (app_id, round_no)     -- weak entity
);

INSERT INTO department VALUES (1,'CSE'),(2,'ECE');
INSERT INTO student VALUES (1,'Aman','Verma','2005-03-10',8.40,1),(2,'Neha','Sahu','2004-11-22',9.10,2);
INSERT INTO student_skill VALUES (1,'SQL'),(1,'Python'),(2,'VLSI');
INSERT INTO company VALUES (1,'TechNova','Pune'),(2,'CircuitWorks','Bengaluru');
INSERT INTO job VALUES (1,1,'Software Engineer',8.5,7.5),(2,2,'Hardware Engineer',7.0,8.0);
INSERT INTO application VALUES (1,1,1,'2026-10-01','Selected'),(2,2,2,'2026-10-02','Shortlisted'),(3,2,1,'2026-10-03','Applied');
INSERT INTO interview VALUES (1,1,'2026-10-10','Pass'),(1,2,'2026-10-12','Pass'),(2,1,'2026-10-15','Pending');

-- Derived attribute
SELECT first_name || ' ' || last_name AS name, date_part('year', age(dob)) AS age FROM student;

SELECT s.first_name, c.name AS company, j.title, a.status, count(i.round_no) AS rounds
FROM application a JOIN student s USING (student_id) JOIN job j USING (job_id)
JOIN company c USING (company_id) LEFT JOIN interview i USING (app_id)
GROUP BY a.app_id, s.first_name, c.name, j.title, a.status ORDER BY a.app_id;
