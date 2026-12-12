"""Generate a fake online shop database of any size.

Runs in its own container: `make datagen` (see the Makefile for options).
Creates (and replaces) one database with customers, products, orders and
order_items. Only primary and foreign keys are indexed, so the data is good
for practising your own indexes.
"""
import argparse
import os
import random
import resource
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
    p.add_argument("--seed", type=int, default=42, help="same seed + same end date = same data")
    p.add_argument("--end-date", type=date.fromisoformat, default=date(2025, 12, 31),
                   help="latest date in the data (fixed, so results don't change from day to day)")
    p.add_argument("--batch", type=int, default=5_000, help="orders generated and inserted per chunk")
    a = p.parse_args()
    if a.customers < 1 or a.products < 1 or a.orders < 0 or a.batch < 1:
        p.error("--customers, --products and --batch must be at least 1, --orders at least 0")

    random.seed(a.seed)
    fake = Faker()
    Faker.seed(a.seed)
    end = a.end_date
    start = time.time()
    print(f"Generating {a.db}: {a.customers:,} customers, {a.products:,} products, "
          f"{a.orders:,} orders (dates up to {end})")

    conn = pymysql.connect(host=os.environ.get("MYSQL_HOST", "mysql"), user="root",
                           password=os.environ["MYSQL_ROOT_PASSWORD"], autocommit=False)
    cur = conn.cursor()
    cur.execute(f"DROP DATABASE IF EXISTS `{a.db}`")
    cur.execute(f"CREATE DATABASE `{a.db}`")
    cur.execute(f"USE `{a.db}`")
    for stmt in filter(str.strip, SCHEMA.split(";")):
        cur.execute(stmt)
    cur.execute("SET foreign_key_checks = 0, unique_checks = 0")

    # Customers: insert in chunks, keep only (id, signup date) for sampling orders
    customer_keys, chunk = [], []
    for cid in range(1, a.customers + 1):
        first, last = fake.first_name(), fake.last_name()
        signup = end - timedelta(days=random.randint(0, 5 * 365))
        chunk.append((cid, first, last, f"{first}.{last}{cid}@{fake.free_email_domain()}".lower(),
                      fake.city(), fake.country(), signup))
        customer_keys.append((cid, signup))
        if len(chunk) >= a.batch or cid == a.customers:
            insert(cur, "customers", ["customer_id", "first_name", "last_name", "email", "city", "country", "signup_date"], chunk, a.batch)
            chunk = []

    # Products: few enough to keep; only (id, price) is needed for order items
    products = []
    for pid in range(1, a.products + 1):
        cat = random.choice(list(CATEGORIES))
        lo, hi = PRICE_RANGE[cat]
        products.append((pid, f"{fake.color_name()} {random.choice(CATEGORIES[cat])}", cat, round(random.uniform(lo, hi), 2)))
    insert(cur, "products", ["product_id", "name", "category", "price"], products, a.batch)
    product_keys = [(pid, price) for pid, _, _, price in products]
    del products

    # Orders + items: generated and inserted one chunk at a time, so memory stays
    # flat however many orders are requested
    n_items, orders, items = 0, [], []
    for oid in range(1, a.orders + 1):
        cid, signup = random.choice(customer_keys)
        order_date = signup + timedelta(days=random.randint(0, max(0, (end - signup).days)))
        status = random.choices(STATUSES, STATUS_WEIGHTS)[0]
        shipped = None
        if status in ("shipped", "delivered"):
            shipped = min(end, order_date + timedelta(days=random.randint(1, 7)))
        orders.append((oid, cid, order_date, status, shipped))
        k = min(len(product_keys), random.choices([1, 2, 3, 4, 5], [35, 30, 20, 10, 5])[0])
        for pid, price in random.sample(product_keys, k=k):
            items.append((oid, pid, random.randint(1, 4), price))
        if len(orders) >= a.batch or oid == a.orders:
            insert(cur, "orders", ["order_id", "customer_id", "order_date", "status", "shipped_date"], orders, a.batch)
            insert(cur, "order_items", ["order_id", "product_id", "quantity", "unit_price"], items, a.batch)
            conn.commit()
            n_items += len(items)
            orders, items = [], []
            if oid % (a.batch * 20) == 0:
                print(f"  {oid:,} orders...")

    cur.execute("SET foreign_key_checks = 1, unique_checks = 1")
    conn.commit()
    conn.close()
    peak_mb = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1024
    print(f"Done in {time.time() - start:.1f}s: database `{a.db}` ({a.customers:,} customers, "
          f"{len(product_keys):,} products, {a.orders:,} orders, {n_items:,} order items), peak memory {peak_mb:.0f} MB")


if __name__ == "__main__":
    main()
