DROP VIEW IF EXISTS v_driver_orders;
DROP TABLE IF EXISTS enterprise_allowed_drivers;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS pricelist;
DROP TABLE IF EXISTS service_center;
DROP TABLE IF EXISTS driver;

CREATE TABLE driver (
    id VARCHAR(10) PRIMARY KEY,
    surname VARCHAR(50) NOT NULL,
    enterprise VARCHAR(100) NOT NULL,
    discount INTEGER NOT NULL CHECK (discount >= 0 AND discount <= 100)
);

CREATE TABLE service_center (
    id VARCHAR(10) PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    owner VARCHAR(100) NOT NULL,
    commission INTEGER NOT NULL CHECK (commission >= 0 AND commission <= 100)
);

CREATE TABLE pricelist (
    id VARCHAR(10) PRIMARY KEY,
    product VARCHAR(100) NOT NULL UNIQUE,
    price NUMERIC(12, 2) NOT NULL CHECK (price > 0),
    supplier VARCHAR(100) NOT NULL,
    max_qty INTEGER NOT NULL CHECK (max_qty > 0)
);

CREATE TABLE orders (
    doc_num VARCHAR(10) PRIMARY KEY,
    order_date VARCHAR(20) NOT NULL CHECK (
        order_date IN (
            'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
            'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь'
        )
    ),
    driver_id VARCHAR(10) NOT NULL REFERENCES driver(id),
    center_id VARCHAR(10) NOT NULL REFERENCES service_center(id),
    product_id VARCHAR(10) NOT NULL REFERENCES pricelist(id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    total NUMERIC(12, 2) NOT NULL CHECK (total >= 0),
    commission_sum NUMERIC(12, 2)
);

INSERT INTO driver (id, surname, enterprise, discount) VALUES
('001', 'Горбунов', 'АТП1', 5),
('002', 'Попов', 'АО "ФорТУНА"', 0),
('003', 'Денисов', 'АО "Автотранс"', 10),
('004', 'Сергеев', 'АО "Автотранс"', 10),
('005', 'Левкин', 'АТП1', 5);

INSERT INTO service_center (id, name, owner, commission) VALUES
('001', 'Окружная дорога1', 'АТП1', 3),
('002', 'Окружная дорога2', 'АТП1', 3),
('003', '123КМ', 'АО "Автотранс"', 2),
('004', 'АЗС12', 'АО "ФорТУНА"', 4),
('005', 'АЗС7', 'АТП1', 3),
('006', 'У поворота', 'АО "ФорТУНА"', 4);

INSERT INTO pricelist (id, product, price, supplier, max_qty) VALUES
('001', 'Бензин АИ-72', 9000, 'АТП1', 10000),
('002', 'Бензин АИ-96', 10000, 'АТП1', 12000),
('003', 'Масло моторное МТ23-12', 7000, 'АО "ФорТУНА"', 7000),
('004', 'Масло моторное УММ-23Т', 18500, 'АО "Автотранс"', 5300),
('005', 'Свеча зажигания', 22000, 'АО "Автотранс"', 200),
('006', 'Прокладка', 6000, 'АТП1', 500),
('007', 'Жидкость смывная', 12000, 'АО "ФорТУНА"', 100);

INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total) VALUES
('12201', 'Январь', '002', '004', '007', 4, 48000),
('12202', 'Январь', '003', '005', '007', 4, 48000),
('12203', 'Январь', '003', '005', '007', 6, 72000),
('12204', 'Февраль', '003', '003', '004', 2, 37000),
('12205', 'Февраль', '004', '002', '001', 40, 360000),
('12206', 'Февраль', '004', '001', '001', 40, 360000),
('12207', 'Март', '003', '001', '001', 20, 180000),
('12208', 'Апрель', '002', '004', '003', 10, 70000),
('12209', 'Апрель', '003', '003', '006', 4, 24000),
('12210', 'Май', '001', '002', '006', 2, 12000),
('12211', 'Май', '003', '006', '003', 2, 14000),
('12212', 'Июнь', '005', '004', '007', 10, 120000),
('12213', 'Июль', '003', '004', '004', 10, 185000),
('12214', 'Июль', '005', '004', '002', 6, 60000),
('12215', 'Август', '002', '006', '005', 4, 88000),
('12216', 'Сентябрь', '001', '004', '005', 6, 132000),
('12217', 'Сентябрь', '003', '001', '007', 40, 480000);

UPDATE orders o
SET total = ROUND(o.total * (100 - d.discount) / 100.0, 2)
FROM driver d
WHERE o.driver_id = d.id;

UPDATE orders o
SET commission_sum = ROUND(o.total * sc.commission / 100.0, 2)
FROM service_center sc
WHERE o.center_id = sc.id;
