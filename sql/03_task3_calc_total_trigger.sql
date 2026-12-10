CREATE OR REPLACE FUNCTION calc_order_total_fn()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_price NUMERIC(12, 2);
    v_discount INTEGER;
    v_commission INTEGER;
BEGIN
    SELECT p.price INTO v_price
    FROM pricelist p
    WHERE p.id = NEW.product_id;

    SELECT d.discount INTO v_discount
    FROM driver d
    WHERE d.id = NEW.driver_id;

    SELECT sc.commission INTO v_commission
    FROM service_center sc
    WHERE sc.id = NEW.center_id;

    IF NEW.total IS NULL THEN
        NEW.total := ROUND(NEW.quantity * v_price * (100 - v_discount) / 100.0, 2);
    END IF;

    IF NEW.commission_sum IS NULL THEN
        NEW.commission_sum := ROUND(NEW.total * v_commission / 100.0, 2);
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_2_calc_order_total ON orders;
CREATE TRIGGER trg_2_calc_order_total
BEFORE INSERT ON orders
FOR EACH ROW
EXECUTE FUNCTION calc_order_total_fn();
