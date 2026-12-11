"""Generate a fake online shop database of any size.

Runs in its own container: `make datagen` (see the Makefile for options).
Creates (and replaces) one database with customers, products, orders and
order_items. Only primary and foreign keys are indexed, so the data is good
for practising your own indexes.
"""
import argparse
import os
import random
import time
from datetime import date, timedelta

import pymysql
from faker import Faker

SCHEMA = """
CREATE TABLE customers (
  customer_id INT PRIMARY KEY,
  first_name  VARCHAR(50)  NOT NULL,
  last_name   VARCHAR(50)  NOT NULL,
  email       VARCHAR(100) NOT NULL,
  city        VARCHAR(50)  NOT NULL,
  country     VARCHAR(60)  NOT NULL,
  signup_date DATE         NOT NULL
);
CREATE TABLE products (
  product_id INT PRIMARY KEY,
  name       VARCHAR(100)  NOT NULL,
  category   VARCHAR(30)   NOT NULL,
  price      DECIMAL(8,2)  NOT NULL
);
CREATE TABLE orders (
  order_id     INT PRIMARY KEY,
  customer_id  INT         NOT NULL,
  order_date   DATE        NOT NULL,
  status       VARCHAR(20) NOT NULL,
  shipped_date DATE,
  FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);
CREATE TABLE order_items (
  order_id   INT          NOT NULL,
  product_id INT          NOT NULL,
  quantity   INT          NOT NULL,
  unit_price DECIMAL(8,2) NOT NULL,
  PRIMARY KEY (order_id, product_id),
  FOREIGN KEY (order_id)   REFERENCES orders (order_id),
  FOREIGN KEY (product_id) REFERENCES products (product_id)
);
"""

CATEGORIES = {
    "Electronics": ["Headphones", "Charger", "Speaker", "Keyboard", "Mouse", "Monitor", "Webcam"],
    "Home":        ["Lamp", "Pillow", "Blanket", "Vase", "Clock", "Rug", "Mirror"],
    "Kitchen":     ["Knife Set", "Pan", "Kettle", "Blender", "Mug", "Cutting Board", "Toaster"],
    "Sports":      ["Yoga Mat", "Dumbbell", "Water Bottle", "Jump Rope", "Backpack", "Tennis Racket"],
    "Books":       ["Novel", "Cookbook", "Biography", "Guide", "Atlas", "Comic"],
    "Toys":        ["Puzzle", "Board Game", "Plush Bear", "Building Set", "Kite", "Robot"],
}
PRICE_RANGE = {"Electronics": (15, 400), "Home": (8, 150), "Kitchen": (5, 200),
               "Sports": (5, 180), "Books": (6, 45), "Toys": (5, 90)}
STATUSES = ["pending", "paid", "shipped", "delivered", "cancelled"]
STATUS_WEIGHTS = [5, 10, 15, 65, 5]


def insert(cur, table, columns, rows, batch):
    sql = f"INSERT INTO {table} ({', '.join(columns)}) VALUES ({', '.join(['%s'] * len(columns))})"
    for i in range(0, len(rows), batch):
        cur.executemany(sql, rows[i:i + batch])


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--db", default="shop_big", help="database to (re)create")
    p.add_argument("--customers", type=int, default=10_000)
    p.add_argument("--products", type=int, default=500)
    p.add_argument("--orders", type=int, default=100_000)
    p.add_argument("--seed", type=int, default=42, help="same seed = same data")
    p.add_argument("--batch", type=int, default=5_000)
    a = p.parse_args()

    random.seed(a.seed)
    fake = Faker()
    Faker.seed(a.seed)
    today = date.today()
    start = time.time()

    print(f"Generating {a.db}: {a.customers:,} customers, {a.products:,} products, {a.orders:,} orders")
    customers = []
    for cid in range(1, a.customers + 1):
        first, last = fake.first_name(), fake.last_name()
        customers.append((cid, first, last,
                          f"{first}.{last}{cid}@{fake.free_email_domain()}".lower(),
                          fake.city(), fake.country(),
                          today - timedelta(days=random.randint(0, 5 * 365))))

    products = []
    for pid in range(1, a.products + 1):
        cat = random.choice(list(CATEGORIES))
        lo, hi = PRICE_RANGE[cat]
        name = f"{fake.color_name()} {random.choice(CATEGORIES[cat])}"
        products.append((pid, name, cat, round(random.uniform(lo, hi), 2)))

    orders, items = [], []
    for oid in range(1, a.orders + 1):
        cust = random.choice(customers)
        signup = cust[6]
        order_date = signup + timedelta(days=random.randint(0, max(0, (today - signup).days)))
        status = random.choices(STATUSES, STATUS_WEIGHTS)[0]
        shipped = None
        if status in ("shipped", "delivered"):
            shipped = min(today, order_date + timedelta(days=random.randint(1, 7)))
        orders.append((oid, cust[0], order_date, status, shipped))
        for prod in random.sample(products, k=random.choices([1, 2, 3, 4, 5], [35, 30, 20, 10, 5])[0]):
            items.append((oid, prod[0], random.randint(1, 4), prod[3]))
    print(f"  generated {len(items):,} order items in {time.time() - start:.1f}s, inserting...")

    conn = pymysql.connect(host=os.environ.get("MYSQL_HOST", "mysql"), user="root",
                           password=os.environ["MYSQL_ROOT_PASSWORD"], autocommit=False)
    with conn.cursor() as cur:
        cur.execute(f"DROP DATABASE IF EXISTS `{a.db}`")
        cur.execute(f"CREATE DATABASE `{a.db}`")
        cur.execute(f"USE `{a.db}`")
        for stmt in filter(str.strip, SCHEMA.split(";")):
            cur.execute(stmt)
        cur.execute("SET foreign_key_checks = 0, unique_checks = 0")
        insert(cur, "customers", ["customer_id", "first_name", "last_name", "email", "city", "country", "signup_date"], customers, a.batch)
        insert(cur, "products", ["product_id", "name", "category", "price"], products, a.batch)
        insert(cur, "orders", ["order_id", "customer_id", "order_date", "status", "shipped_date"], orders, a.batch)
        insert(cur, "order_items", ["order_id", "product_id", "quantity", "unit_price"], items, a.batch)
        cur.execute("SET foreign_key_checks = 1, unique_checks = 1")
    conn.commit()
    conn.close()
    print(f"Done in {time.time() - start:.1f}s: database `{a.db}` "
          f"({len(customers):,} customers, {len(products):,} products, {len(orders):,} orders, {len(items):,} order items)")


if __name__ == "__main__":
    main()
