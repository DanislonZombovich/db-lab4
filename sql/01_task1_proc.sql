INSERT INTO driver (id, surname, enterprise, discount)
VALUES ('006', 'Иванов', 'АТП1', 5);

CREATE OR REPLACE PROCEDURE get_driver_last_trip(
    IN p_driver_id VARCHAR(10),
    OUT info TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_surname VARCHAR(50);
    v_date VARCHAR(20);
    v_center VARCHAR(100);
    v_product VARCHAR(100);
BEGIN
    SELECT d.surname INTO v_surname
    FROM driver d
    WHERE d.id = p_driver_id;

    IF NOT FOUND THEN
        info := 'Водитель с ID ' || p_driver_id || ' не найден.';
        RETURN;
    END IF;

    SELECT o.order_date, sc.name, p.product
    INTO v_date, v_center, v_product
    FROM orders o
    JOIN service_center sc ON o.center_id = sc.id
    JOIN pricelist p ON o.product_id = p.id
    WHERE o.driver_id = p_driver_id
    ORDER BY CASE o.order_date
        WHEN 'Январь' THEN 1 WHEN 'Февраль' THEN 2 WHEN 'Март' THEN 3
        WHEN 'Апрель' THEN 4 WHEN 'Май' THEN 5 WHEN 'Июнь' THEN 6
        WHEN 'Июль' THEN 7 WHEN 'Август' THEN 8 WHEN 'Сентябрь' THEN 9
        WHEN 'Октябрь' THEN 10 WHEN 'Ноябрь' THEN 11 WHEN 'Декабрь' THEN 12
    END DESC, o.doc_num DESC
    LIMIT 1;

    IF NOT FOUND THEN
        info := 'Водитель ' || p_driver_id || ' (' || v_surname || ') еще не использовался в перевозках.';
    ELSE
        info := 'Водитель ' || p_driver_id || ' (' || v_surname || '), последняя перевозка: ' ||
                v_date || ', ' || v_center || ', ' || v_product || '.';
    END IF;
END;
$$;
