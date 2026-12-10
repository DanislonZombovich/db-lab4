CREATE TABLE enterprise_allowed_drivers (
    enterprise VARCHAR(100) NOT NULL,
    driver_id VARCHAR(10) NOT NULL REFERENCES driver(id) ON DELETE CASCADE,
    PRIMARY KEY (enterprise, driver_id)
);

INSERT INTO enterprise_allowed_drivers (enterprise, driver_id) VALUES
('АТП1', '001'),
('АТП1', '003'),
('АТП1', '004'),
('АТП1', '005'),
('АТП1', '006'),
('АО "Автотранс"', '003'),
('АО "Автотранс"', '004'),
('АО "ФорТУНА"', '001'),
('АО "ФорТУНА"', '002'),
('АО "ФорТУНА"', '003'),
('АО "ФорТУНА"', '005');

CREATE OR REPLACE FUNCTION check_driver_allowed_fn()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_owner VARCHAR(100);
BEGIN
    SELECT sc.owner INTO v_owner
    FROM service_center sc
    WHERE sc.id = NEW.center_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Центр обслуживания с ID % не найден.', NEW.center_id;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM enterprise_allowed_drivers ead
        WHERE ead.enterprise = v_owner
          AND ead.driver_id = NEW.driver_id
    ) THEN
        RAISE EXCEPTION 'Водитель % не входит в список допустимых для автопредприятия %.',
            NEW.driver_id, v_owner;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_1_check_driver_enterprise ON orders;
CREATE TRIGGER trg_1_check_driver_enterprise
BEFORE INSERT OR UPDATE OF driver_id, center_id ON orders
FOR EACH ROW
EXECUTE FUNCTION check_driver_allowed_fn();
