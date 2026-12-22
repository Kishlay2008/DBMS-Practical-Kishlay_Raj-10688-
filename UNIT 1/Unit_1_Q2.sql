-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 1
-- Question No : 1.2
-- Title       : Relational Database Design for a Clinic
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q12 CASCADE;
CREATE SCHEMA q12;
SET search_path TO q12;

/*
# Q1.2 Clinic Database Design

## Data dictionary
| Table | Attribute | Type | Constraint / meaning |
|---|---|---|---|
| patient | patient_id | SERIAL | PK |
| patient | name, dob, phone | VARCHAR, DATE, VARCHAR | required; phone unique |
| doctor | doctor_id | SERIAL | PK |
| doctor | name, specialization, fee | VARCHAR, VARCHAR, NUMERIC | fee >= 0 |
| appointment | appt_id | SERIAL | PK |
| appointment | patient_id, doctor_id | INT | FK |
| appointment | appt_time, status | TIMESTAMP, VARCHAR | one doctor per time slot; Booked/Done/Cancelled |
| prescription | presc_id, appt_id | SERIAL, INT | PK, FK |
| prescription | medicine, dosage | VARCHAR | required |
| bill | bill_id, appt_id | SERIAL, INT | PK, unique FK |
| bill | amount, paid | NUMERIC, BOOLEAN | amount >= 0 |

## Schema and instance
The **schema** is the structure (tables, columns, constraints) and changes rarely. The **instance** is the data stored at a particular moment, such as patient Ravi Kumar's appointment, and changes often.

## Why a DBMS instead of files
- **Redundancy:** patient details are stored once and referenced by id.
- **Consistency:** keys and constraints reject invalid data and double booking.
- **Concurrent access:** transactions and locks let many staff work safely.
- **Recovery:** logging, rollback and backups restore a consistent state after failure.
*/

CREATE TABLE patient (
  patient_id SERIAL PRIMARY KEY,
  name  VARCHAR(60) NOT NULL,
  dob   DATE NOT NULL,
  phone VARCHAR(15) NOT NULL UNIQUE
);
CREATE TABLE doctor (
  doctor_id SERIAL PRIMARY KEY,
  name      VARCHAR(60) NOT NULL,
  specialization VARCHAR(40) NOT NULL,
  fee NUMERIC(8,2) NOT NULL CHECK (fee >= 0)
);
CREATE TABLE appointment (
  appt_id    SERIAL PRIMARY KEY,
  patient_id INT NOT NULL REFERENCES patient,
  doctor_id  INT NOT NULL REFERENCES doctor,
  appt_time  TIMESTAMP NOT NULL,
  status VARCHAR(10) NOT NULL DEFAULT 'Booked' CHECK (status IN ('Booked','Done','Cancelled')),
  UNIQUE (doctor_id, appt_time)
);
CREATE TABLE prescription (
  presc_id SERIAL PRIMARY KEY,
  appt_id  INT NOT NULL REFERENCES appointment,
  medicine VARCHAR(60) NOT NULL,
  dosage   VARCHAR(40) NOT NULL
);
CREATE TABLE bill (
  bill_id SERIAL PRIMARY KEY,
  appt_id INT NOT NULL UNIQUE REFERENCES appointment,
  amount  NUMERIC(8,2) NOT NULL CHECK (amount >= 0),
  paid    BOOLEAN NOT NULL DEFAULT FALSE
);

-- DATABASE INSTANCE (sample records)
INSERT INTO patient(name,dob,phone) VALUES ('Ravi Kumar','1995-04-12','9000000001'),('Sita Devi','1988-09-30','9000000002');
INSERT INTO doctor(name,specialization,fee) VALUES ('Dr. Mehta','General',400),('Dr. Rao','Cardiology',800);
INSERT INTO appointment(patient_id,doctor_id,appt_time,status) VALUES (1,1,'2026-12-01 10:00','Done'),(2,2,'2026-12-02 11:00','Booked');
INSERT INTO prescription(appt_id,medicine,dosage) VALUES (1,'Paracetamol 500mg','1-0-1 for 3 days');
INSERT INTO bill(appt_id,amount,paid) VALUES (1,400,TRUE);

-- SCHEMA (structure), as stored in the system catalog
SELECT table_name, column_name, data_type FROM information_schema.columns
WHERE table_schema = 'q12' ORDER BY table_name, ordinal_position;

-- INSTANCE (data at this moment)
SELECT a.appt_id, p.name AS patient, d.name AS doctor, a.appt_time, a.status
FROM appointment a JOIN patient p USING (patient_id) JOIN doctor d USING (doctor_id) ORDER BY 1;

-- Consistency: double booking is rejected (expected ERROR)
INSERT INTO appointment(patient_id,doctor_id,appt_time) VALUES (2,1,'2026-12-01 10:00');

-- Recovery: an incomplete operation is undone
BEGIN;
UPDATE bill SET paid = FALSE WHERE bill_id = 1;
ROLLBACK;
SELECT * FROM bill;
