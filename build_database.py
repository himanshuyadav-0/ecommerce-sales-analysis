"""Load the raw Olist CSV files into a SQLite database and create the clean views.

Run from anywhere:  python src/build_database.py
"""
import sqlite3
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"
DB = ROOT / "data" / "olist.db"

TABLES = {
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "customers": "olist_customers_dataset.csv",
    "payments": "olist_order_payments_dataset.csv",
    "reviews": "olist_order_reviews_dataset.csv",
    "products": "olist_products_dataset.csv",
    "category_translation": "product_category_name_translation.csv",
}


def main():
    DB.unlink(missing_ok=True)
    con = sqlite3.connect(DB)
    for table, filename in TABLES.items():
        df = pd.read_csv(RAW / filename)
        df.to_sql(table, con, index=False)
        print(f"{table:22s}{len(df):>9,} rows")

    con.executescript((ROOT / "sql" / "01_clean_views.sql").read_text())
    con.commit()
    rows = con.execute("SELECT COUNT(*) FROM order_summary").fetchone()[0]
    print(f"{'order_summary':22s}{rows:>9,} rows (clean, one per delivered order)")
    con.close()


if __name__ == "__main__":
    main()
