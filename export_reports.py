"""Create the Excel report and the CSV files used by Power BI."""
import re
import sqlite3
from pathlib import Path

import pandas as pd
from openpyxl.chart import BarChart, LineChart, Reference
from openpyxl.styles import Font, PatternFill
from openpyxl.utils import get_column_letter

ROOT = Path(__file__).resolve().parents[1]
con = sqlite3.connect(ROOT / "data" / "olist.db")
sql_text = (ROOT / "sql" / "02_analysis.sql").read_text()
QUERIES = dict(q.split("\n", 1) for q in re.split(r"-- name: ", sql_text)[1:])


def export_excel():
    monthly = pd.read_sql(QUERIES["monthly_sales"], con).drop(columns="growth_pct")
    category = pd.read_sql(QUERIES["category_sales"], con)[["category", "items", "revenue"]]
    state = pd.read_sql(QUERIES["state_sales"], con).drop(columns="share_pct")
    repeat = pd.read_sql(QUERIES["repeat_customers"], con)[["customer_type", "customers"]]
    late = pd.read_sql(QUERIES["late_vs_review"], con)

    path = ROOT / "reports" / "sales_report.xlsx"
    path.parent.mkdir(exist_ok=True)
    with pd.ExcelWriter(path, engine="openpyxl") as xl:
        pd.DataFrame().to_excel(xl, sheet_name="Summary")
        for name, df in [("Monthly", monthly), ("Categories", category), ("States", state),
                         ("Customers", repeat), ("Delivery", late)]:
            df.to_excel(xl, sheet_name=name, index=False)
        wb = xl.book

        # Growth, order value and shares are live formulas.
        ws = wb["Monthly"]
        n = len(monthly) + 1
        ws["D1"], ws["E1"] = "avg_order_value", "growth"
        for r in range(2, n + 1):
            ws[f"D{r}"] = f"=C{r}/B{r}"
            ws[f"D{r}"].number_format = "#,##0.00"
            if r > 2:
                ws[f"E{r}"] = f"=C{r}/C{r-1}-1"
                ws[f"E{r}"].number_format = "0.0%"
        m = len(category) + 1
        ws = wb["Categories"]
        ws["D1"] = "share"
        for r in range(2, m + 1):
            ws[f"D{r}"] = f"=C{r}/SUM($C$2:$C${m})"
            ws[f"D{r}"].number_format = "0.0%"

        ws = wb["Summary"]
        ws["A1"] = "E-commerce sales summary (Jan 2017 - Aug 2018, delivered orders)"
        ws["A1"].font = Font(bold=True, size=14)
        rows = [("Revenue (R$)", f"=SUM(Monthly!C2:C{n})", "#,##0"),
                ("Orders", f"=SUM(Monthly!B2:B{n})", "#,##0"),
                ("Average order value (R$)", "=B3/B4", "#,##0.00"),
                ("Customers", "=SUM(Customers!B2:B3)", "#,##0"),
                ("Repeat customer rate", '=SUMIF(Customers!A2:A3,"Repeat",Customers!B2:B3)/B6', "0.0%"),
                ("Best month", f"=INDEX(Monthly!A2:A{n},MATCH(MAX(Monthly!C2:C{n}),Monthly!C2:C{n},0))", "@")]
        for r, (label, formula, fmt) in enumerate(rows, 3):
            ws[f"A{r}"], ws[f"B{r}"] = label, formula
            ws[f"B{r}"].number_format = fmt

        line = LineChart()
        line.title, line.legend = "Monthly revenue (R$)", None
        line.add_data(Reference(wb["Monthly"], min_col=3, min_row=1, max_row=n), titles_from_data=True)
        line.set_categories(Reference(wb["Monthly"], min_col=1, min_row=2, max_row=n))
        bar = BarChart()
        bar.title, bar.legend = "Top 10 categories by revenue (R$)", None
        bar.type = "bar"
        bar.y_axis.numFmt, line.y_axis.numFmt = "#,##0", "#,##0"
        bar.add_data(Reference(wb["Categories"], min_col=3, min_row=1, max_row=11), titles_from_data=True)
        bar.set_categories(Reference(wb["Categories"], min_col=1, min_row=2, max_row=11))
        bar.x_axis.scaling.orientation = "maxMin"
        for chart, cell in [(line, "A11"), (bar, "A29")]:
            chart.width, chart.height = 22, 8.5
            chart.x_axis.delete = chart.y_axis.delete = False
            ws.add_chart(chart, cell)

        for ws in wb:
            if ws.title != "Summary":
                ws.freeze_panes = "A2"
                for c in ws[1]:
                    c.font = Font(bold=True)
                    c.fill = PatternFill("solid", fgColor="DCE9F9")
                for row in ws.iter_rows(min_row=2):
                    for c in row:
                        if ws.cell(1, c.column).value == "revenue":
                            c.number_format = "#,##0"
            for i in range(1, ws.max_column + 1):
                ws.column_dimensions[get_column_letter(i)].width = 32 if i == 1 else 21
    print("Saved", path.relative_to(ROOT))


def export_powerbi():
    out = ROOT / "powerbi" / "data"
    out.mkdir(parents=True, exist_ok=True)
    tables = {
        "fact_orders": """SELECT order_id, customer_unique_id, customer_state, date(purchased_at) AS order_date,
                                 items, revenue, freight, review_score,
                                 ROUND(delivery_days, 1) AS delivery_days, is_late FROM order_summary""",
        "fact_items": "SELECT order_id, category, price FROM item_sales",
    }
    for name, query in tables.items():
        df = pd.read_sql(query, con)
        if "is_late" in df:
            df["is_late"] = df["is_late"].astype("Int64")
        df.to_csv(out / f"{name}.csv", index=False)
        print(f"Saved powerbi/data/{name}.csv ({len(df):,} rows)")


if __name__ == "__main__":
    export_excel()
    export_powerbi()
