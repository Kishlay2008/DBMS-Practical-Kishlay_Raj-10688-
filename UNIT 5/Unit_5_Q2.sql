-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 5
-- Question No : 5.2
-- Title       : Automated Audit Trail using Triggers
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q52 CASCADE;
CREATE SCHEMA q52;
SET search_path TO q52;

CREATE TABLE product (product_id INT PRIMARY KEY, name VARCHAR(40) NOT NULL,
  price NUMERIC(10,2) NOT NULL CHECK (price > 0), stock INT NOT NULL CHECK (stock >= 0));
CREATE TABLE product_audit (audit_id SERIAL PRIMARY KEY, product_id INT, operation TEXT,
  old_price NUMERIC, new_price NUMERIC, old_stock INT, new_stock INT,
  changed_at TIMESTAMP DEFAULT now(), changed_by TEXT);

CREATE FUNCTION audit_product() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = q52, pg_temp AS $$
DECLARE who TEXT := coalesce(nullif(current_setting('role'),'none'), session_user);
BEGIN
  IF TG_OP = 'DELETE' THEN
    INSERT INTO product_audit(product_id,operation,old_price,old_stock,changed_by)
    VALUES (OLD.product_id,TG_OP,OLD.price,OLD.stock,who);
    RETURN OLD;
  END IF;
  IF (OLD.price,OLD.stock) IS DISTINCT FROM (NEW.price,NEW.stock) THEN
    INSERT INTO product_audit(product_id,operation,old_price,new_price,old_stock,new_stock,changed_by)
    VALUES (OLD.product_id,TG_OP,OLD.price,NEW.price,OLD.stock,NEW.stock,who);
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER trg_product_audit AFTER UPDATE OR DELETE ON product
  FOR EACH ROW EXECUTE FUNCTION audit_product();

INSERT INTO product VALUES (1,'Laptop',55000,10),(2,'Mouse',600,100),(3,'Keyboard',900,50);

-- Roles with least privilege
DROP ROLE IF EXISTS app_admin, inventory_manager, readonly_auditor;
CREATE ROLE app_admin; CREATE ROLE inventory_manager; CREATE ROLE readonly_auditor;
GRANT USAGE ON SCHEMA q52 TO app_admin, inventory_manager, readonly_auditor;
GRANT SELECT, INSERT, UPDATE, DELETE ON product TO app_admin;
GRANT USAGE ON SEQUENCE product_audit_audit_id_seq TO app_admin;
GRANT SELECT ON product_audit TO app_admin, readonly_auditor;
GRANT SELECT, UPDATE (price, stock) ON product TO inventory_manager;
GRANT SELECT ON product TO readonly_auditor;

SET ROLE inventory_manager;
UPDATE product SET stock = 8 WHERE product_id = 1;      -- permitted
UPDATE product SET price = 650 WHERE product_id = 2;    -- permitted
DELETE FROM product WHERE product_id = 3;               -- denied
SELECT * FROM product_audit;                            -- denied
RESET ROLE;

SET ROLE readonly_auditor;
SELECT * FROM product ORDER BY 1;                       -- permitted
UPDATE product SET stock = 0;                           -- denied
RESET ROLE;

SET ROLE app_admin;
DELETE FROM product WHERE product_id = 3;               -- permitted
RESET ROLE;

-- Verify audit records
SET ROLE readonly_auditor;
SELECT audit_id, product_id, operation, old_price, new_price, old_stock, new_stock, changed_by, changed_at
FROM product_audit ORDER BY audit_id;
RESET ROLE;
