import os
from playwright.sync_api import sync_playwright

os.makedirs("screenshots", exist_ok=True)

def read_sql(filename):
    with open(os.path.join("sql", filename), "r", encoding="utf-8") as f:
        return f.read().strip()

def run_and_capture(page, sql, out_path, allow_error=False, width=1020):
    page.goto(
        "http://localhost:8089/?pgsql=postgres&username=postgres&db=lab4&ns=public&sql=",
        wait_until="domcontentloaded",
    )
    page.evaluate(
        """(sqlText) => {
            const ta = document.querySelector('textarea[name="query"]');
            ta.value = sqlText;
            const pre = document.querySelector('pre.jush-sql');
            if (pre) pre.textContent = sqlText;
        }""",
        sql,
    )
    page.click('input[type="submit"][value="Execute"]')
    page.wait_for_load_state("domcontentloaded")
    page.wait_for_selector(
        "#content p.message, #content p.error, #content table.odds, #content pre.jush-sql"
    )
    err_count = page.locator("#content p.error").count()
    if err_count > 0 and not allow_error:
        err_text = page.locator("#content p.error").inner_text()
        raise RuntimeError(f"SQL error for {out_path}: {err_text}")
    if err_count == 0 and allow_error:
        raise RuntimeError(f"Expected SQL error for {out_path}, but succeeded")
    box_h = page.evaluate(
        """() => {
            const form = document.querySelector('#form');
            if (form) form.style.display = 'none';
            const content = document.getElementById('content');
            const menu = document.getElementById('menu');
            const cRect = content.getBoundingClientRect();
            const mRect = menu ? menu.getBoundingClientRect() : {bottom: 0};
            return Math.ceil(Math.max(cRect.bottom, mRect.bottom)) + 18;
        }"""
    )
    page.set_viewport_size({"width": width, "height": max(340, box_h)})
    page.screenshot(path=out_path, full_page=True)

with sync_playwright() as p:
    browser = p.chromium.launch(
        executable_path="/opt/google/chrome/google-chrome",
        headless=True,
        args=["--no-sandbox", "--disable-gpu"],
    )
    page = browser.new_page(viewport={"width": 1020, "height": 800}, device_scale_factor=2)
    page.set_default_timeout(15000)

    page.goto("http://localhost:8089/", wait_until="domcontentloaded")
    page.select_option('select[name="auth[driver]"]', "pgsql")
    page.fill('input[name="auth[server]"]', "postgres")
    page.fill('input[name="auth[username]"]', "postgres")
    page.fill('input[name="auth[password]"]', "lab4password")
    page.fill('input[name="auth[db]"]', "lab4")
    page.click('input[type="submit"][value="Login"]')
    page.wait_for_load_state("domcontentloaded")

    run_and_capture(page, read_sql("00_init_lab3_base.sql"), "screenshots/00_init_base.png")

    run_and_capture(page, read_sql("01_task1_proc.sql"), "screenshots/01_proc_def.png")
    run_and_capture(page, "CALL get_driver_last_trip('003', NULL);", "screenshots/01_case1_has_trips.png")
    run_and_capture(page, "CALL get_driver_last_trip('006', NULL);", "screenshots/01_case2_no_trips.png")
    run_and_capture(page, "CALL get_driver_last_trip('999', NULL);", "screenshots/01_case3_not_found.png")

    run_and_capture(
        page,
        read_sql("02_task2_allowed_drivers.sql")
        + "\n\nSELECT * FROM enterprise_allowed_drivers ORDER BY enterprise, driver_id;",
        "screenshots/02_table_trigger.png",
    )
    run_and_capture(
        page,
        "BEGIN;\n"
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total)\n"
        "VALUES ('12218', 'Октябрь', '002', '004', '003', 2, 14000);\n"
        "SELECT doc_num, order_date, driver_id, center_id, product_id, quantity, total, commission_sum\n"
        "FROM orders WHERE doc_num = '12218';\n"
        "ROLLBACK;",
        "screenshots/02_case1_allowed_insert.png",
    )
    run_and_capture(
        page,
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total)\n"
        "VALUES ('12219', 'Октябрь', '002', '001', '001', 5, 45000);",
        "screenshots/02_case2_forbidden_insert.png",
        allow_error=True,
    )
    run_and_capture(
        page,
        "UPDATE orders SET center_id = '001' WHERE doc_num = '12201';",
        "screenshots/02_case3_forbidden_update.png",
        allow_error=True,
    )

    run_and_capture(page, read_sql("03_task3_calc_total_trigger.sql"), "screenshots/03_trigger_def.png")
    run_and_capture(
        page,
        "BEGIN;\n"
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity)\n"
        "VALUES ('12220', 'Октябрь', '003', '001', '001', 5);\n"
        "SELECT doc_num, driver_id, center_id, product_id, quantity, total, commission_sum\n"
        "FROM orders WHERE doc_num = '12220';\n"
        "ROLLBACK;",
        "screenshots/03_case1_omitted_total.png",
    )
    run_and_capture(
        page,
        "BEGIN;\n"
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total)\n"
        "VALUES ('12221', 'Ноябрь', '002', '004', '003', 3, NULL);\n"
        "SELECT doc_num, driver_id, center_id, product_id, quantity, total, commission_sum\n"
        "FROM orders WHERE doc_num = '12221';\n"
        "ROLLBACK;",
        "screenshots/03_case2_null_total.png",
    )
    run_and_capture(
        page,
        "BEGIN;\n"
        "INSERT INTO orders (doc_num, order_date, driver_id, center_id, product_id, quantity, total)\n"
        "VALUES ('12222', 'Декабрь', '003', '001', '001', 5, 50000.00);\n"
        "SELECT doc_num, driver_id, center_id, product_id, quantity, total, commission_sum\n"
        "FROM orders WHERE doc_num = '12222';\n"
        "ROLLBACK;",
        "screenshots/03_case3_explicit_total.png",
    )

    run_and_capture(
        page,
        read_sql("04_task4_view_and_trigger.sql")
        + "\n\nSELECT * FROM v_driver_orders ORDER BY surname, order_date, quantity;",
        "screenshots/04_view_trigger_def.png",
    )
    run_and_capture(
        page,
        "BEGIN;\n"
        "SELECT * FROM v_driver_orders WHERE surname = 'Горбунов' ORDER BY order_date;\n"
        "UPDATE v_driver_orders SET discount = 20 WHERE surname = 'Горбунов';\n"
        "SELECT * FROM v_driver_orders WHERE surname = 'Горбунов' ORDER BY order_date;\n"
        "ROLLBACK;",
        "screenshots/04_case1_update_discount.png",
    )
    run_and_capture(
        page,
        "UPDATE v_driver_orders SET discount = 150 WHERE surname = 'Горбунов';",
        "screenshots/04_case2_invalid_discount.png",
        allow_error=True,
    )
    run_and_capture(
        page,
        "UPDATE v_driver_orders SET total = 1000 WHERE surname = 'Попов';",
        "screenshots/04_case3_readonly_field.png",
        allow_error=True,
    )

    browser.close()
    print("ALL_SCREENSHOTS_CAPTURED")
