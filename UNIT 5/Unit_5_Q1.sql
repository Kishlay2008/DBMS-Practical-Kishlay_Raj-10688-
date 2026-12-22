-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 5
-- Question No : 5.1
-- Title       : PL/pgSQL Stored Procedure and Function Toolkit
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q51 CASCADE;
CREATE SCHEMA q51;
SET search_path TO q51;

CREATE TABLE employee (
  emp_id INT PRIMARY KEY, name VARCHAR(40) NOT NULL, dept VARCHAR(20) NOT NULL,
  basic NUMERIC(10,2) CHECK (basic >= 0), allowance NUMERIC(10,2) DEFAULT 0, deduction NUMERIC(10,2) DEFAULT 0);
CREATE TABLE salary_transaction (
  txn_id SERIAL PRIMARY KEY, emp_id INT REFERENCES employee, pay_month DATE NOT NULL,
  net_salary NUMERIC(10,2) NOT NULL, grade TEXT, processed_at TIMESTAMP DEFAULT now(),
  UNIQUE (emp_id, pay_month));
INSERT INTO employee VALUES (1,'Aman','IT',50000,8000,3000),(2,'Neha','IT',70000,10000,5000),
 (3,'Ravi','HR',40000,5000,2000),(4,'Priya','IT',20000,1000,25000);

-- Function
CREATE FUNCTION net_salary(p_basic NUMERIC, p_allow NUMERIC, p_ded NUMERIC) RETURNS NUMERIC LANGUAGE plpgsql AS $$
BEGIN
  IF p_basic IS NULL OR p_allow IS NULL OR p_ded IS NULL OR least(p_basic,p_allow,p_ded) < 0 THEN
    RAISE EXCEPTION 'Salary components must be non-null and non-negative';
  END IF;
  IF p_ded > p_basic + p_allow THEN
    RAISE EXCEPTION 'Deduction exceeds gross salary';
  END IF;
  RETURN p_basic + p_allow - p_ded;
END $$;

-- Procedure with cursor, loop, IF/ELSE and exception handling
CREATE PROCEDURE process_payroll(p_dept TEXT, p_month DATE) LANGUAGE plpgsql SET search_path = q51 AS $$
DECLARE
  cur CURSOR FOR SELECT * FROM employee WHERE dept = p_dept ORDER BY emp_id;
  e employee%ROWTYPE;
  v_net NUMERIC; v_grade TEXT; v_count INT := 0;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM employee WHERE dept = p_dept) THEN
    RAISE EXCEPTION 'No employees in department %', p_dept;
  END IF;
  OPEN cur;
  LOOP
    FETCH cur INTO e;
    EXIT WHEN NOT FOUND;
    BEGIN
      v_net := net_salary(e.basic, e.allowance, e.deduction);
      IF v_net >= 60000 THEN v_grade := 'High'; ELSE v_grade := 'Standard'; END IF;
      INSERT INTO salary_transaction(emp_id,pay_month,net_salary,grade) VALUES (e.emp_id,p_month,v_net,v_grade);
      v_count := v_count + 1;
    EXCEPTION
      WHEN unique_violation THEN RAISE NOTICE '% already paid for %', e.name, p_month;
      WHEN raise_exception THEN RAISE NOTICE 'Skipped %: %', e.name, SQLERRM;
    END;
  END LOOP;
  CLOSE cur;
  RAISE NOTICE 'Processed % employee(s) of %', v_count, p_dept;
END $$;

-- Valid tests
SELECT net_salary(50000,8000,3000);
CALL process_payroll('IT','2026-12-01');
SELECT emp_id, pay_month, net_salary, grade FROM salary_transaction ORDER BY emp_id;
-- Invalid tests
CALL process_payroll('IT','2026-12-01');     -- duplicate month
CALL process_payroll('Sales','2026-12-01');  -- unknown department
SELECT net_salary(-100,0,0);                 -- negative value
