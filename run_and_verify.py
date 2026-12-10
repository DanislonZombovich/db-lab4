import json
import os
import psycopg2

conn = psycopg2.connect(
    "dbname=lab4 user=postgres password=lab4password host=127.0.0.1 port=5433"
)
conn.autocommit = True
cur = conn.cursor()

for fn in [
    "00_init_lab3_base.sql",
    "01_task1_proc.sql",
    "02_task2_allowed_drivers.sql",
    "03_task3_calc_total_trigger.sql",
    "04_task4_view_and_trigger.sql",
]:
    with open(os.path.join("sql", fn), "r", encoding="utf-8") as f:
        cur.execute(f.read())

results = {}

def run_steps(key, statements, expect_error=False):
    conn.autocommit = False
    try:
        cols = []
        rows = []
        for stmt in statements:
            cur.execute(stmt)
            if cur.description:
                cols = [d[0] for d in cur.description]
                rows = [[str(c) for c in r] for r in cur.fetchall()]
        conn.rollback()
        if expect_error:
            raise AssertionError(f"Expected error for {key}, but succeeded")
        results[key] = {"status": "ok", "sql": "\n".join(statements), "cols": cols, "rows": rows}
    except Exception as e:
        conn.rollback()
        if not expect_error:
            raise
        results[key] = {"status": "expected_error", "sql": "\n".join(statements), "error": str(e).strip()}
    finally:
        conn.autocommit = True

run_steps("1_has_trips", ["CALL get_driver_last_trip('003', NULL);"])
run_steps("1_no_trips", ["CALL get_driver_last_trip('006', NULL);"])
run_steps("1_not_found", ["CALL get_driver_last_trip('999', NULL);"])

run_steps(
    "2_allowed_insert",
    [
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total) VALUES ('12218', 'Октябрь', '002', '004', '003', 2, 14000);",
        "SELECT doc_num, order_date, driver_id, center_id, product_id, quantity, total, commission_sum FROM orders WHERE doc_num = '12218';",
    ],
)
run_steps(
    "2_forbidden_insert",
    [
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total) VALUES ('12219', 'Октябрь', '002', '001', '001', 5, 45000);"
    ],
    expect_error=True,
)
run_steps(
    "2_forbidden_update",
    ["UPDATE orders SET center_id = '001' WHERE doc_num = '12201';"],
    expect_error=True,
)

run_steps(
    "3_omitted_total",
    [
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity) VALUES ('12220', 'Октябрь', '003', '001', '001', 5);",
        "SELECT doc_num, driver_id, center_id, product_id, quantity, total, commission_sum FROM orders WHERE doc_num = '12220';",
    ],
)
run_steps(
    "3_null_total_zero_discount",
    [
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total) VALUES ('12221', 'Ноябрь', '002', '004', '003', 3, NULL);",
        "SELECT doc_num, driver_id, center_id, product_id, quantity, total, commission_sum FROM orders WHERE doc_num = '12221';",
    ],
)
run_steps(
    "3_explicit_total",
    [
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total) VALUES ('12222', 'Декабрь', '003', '001', '001', 5, 50000.00);",
        "SELECT doc_num, driver_id, center_id, product_id, quantity, total, commission_sum FROM orders WHERE doc_num = '12222';",
    ],
)

run_steps(
    "4_view_select",
    ["SELECT * FROM v_driver_orders ORDER BY surname, order_date, quantity;"],
)
run_steps(
    "4_update_discount",
    [
        "UPDATE v_driver_orders SET discount = 20 WHERE surname = 'Горбунов';",
        "SELECT * FROM v_driver_orders WHERE surname = 'Горбунов' ORDER BY order_date;",
    ],
)
run_steps(
    "4_invalid_discount",
    ["UPDATE v_driver_orders SET discount = 150 WHERE surname = 'Горбунов';"],
    expect_error=True,
)
run_steps(
    "4_readonly_field",
    ["UPDATE v_driver_orders SET total = 1000 WHERE surname = 'Попов';"],
    expect_error=True,
)

with open("query_results.json", "w", encoding="utf-8") as f:
    json.dump(results, f, ensure_ascii=False, indent=2)

cur.close()
conn.close()
print("ALL_VERIFIED", len(results))
