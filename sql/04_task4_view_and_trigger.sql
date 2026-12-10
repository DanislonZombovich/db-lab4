CREATE OR REPLACE VIEW v_driver_orders AS
SELECT d.surname, o.order_date, d.discount, d.enterprise, o.quantity, o.total
FROM orders o
JOIN driver d ON o.driver_id = d.id;

CREATE OR REPLACE FUNCTION update_v_driver_orders_fn()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_driver_id VARCHAR(10);
BEGIN
    IF NEW.surname IS DISTINCT FROM OLD.surname OR NEW.order_date IS DISTINCT FROM OLD.order_date
       OR NEW.enterprise IS DISTINCT FROM OLD.enterprise OR NEW.quantity IS DISTINCT FROM OLD.quantity
       OR NEW.total IS DISTINCT FROM OLD.total THEN
        RAISE EXCEPTION 'Через представление разрешено изменять только поле льготы (discount).';
    END IF;
    IF NEW.discount IS NULL OR NEW.discount < 0 OR NEW.discount > 100 THEN
        RAISE EXCEPTION 'Некорректное значение льготы: %. Допустимый диапазон от 0 до 100.', NEW.discount;
    END IF;
    SELECT d.id INTO v_driver_id FROM driver d
    WHERE d.surname = OLD.surname AND d.enterprise = OLD.enterprise LIMIT 1;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Водитель % (%) не найден.', OLD.surname, OLD.enterprise;
    END IF;
    UPDATE driver SET discount = NEW.discount WHERE id = v_driver_id;
    UPDATE orders o
    SET total = ROUND(o.quantity * p.price * (100 - NEW.discount) / 100.0, 2),
        commission_sum = ROUND(ROUND(o.quantity * p.price * (100 - NEW.discount) / 100.0, 2) * sc.commission / 100.0, 2)
    FROM pricelist p, service_center sc
    WHERE o.product_id = p.id AND o.center_id = sc.id AND o.driver_id = v_driver_id;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_v_driver_orders_update ON v_driver_orders;
CREATE TRIGGER trg_v_driver_orders_update
INSTEAD OF UPDATE ON v_driver_orders
FOR EACH ROW
EXECUTE FUNCTION update_v_driver_orders_fn();
