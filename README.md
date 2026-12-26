# E-commerce Sales and Customer Analysis

Analysis of 96,211 delivered orders from Olist, a Brazilian online marketplace (January 2017 to August 2018), using SQL, Python, Excel and statistics.

## Key findings

| Finding | Evidence |
|---|---|
| Growth came from more orders, not bigger baskets | Jan-Aug revenue up 141% year on year; average order value stayed near R$ 137 |
| Revenue is concentrated | Top 10 categories = 62% of revenue; São Paulo state = 38% |
| Customers rarely return | Only 3% ordered more than once |
| Late orders get much worse reviews | 2.27 stars late vs 4.29 on time; 62% vs 9% gave 1-2 stars |


## Power BI Dashboard
![E-commerce Sales Dashboard](powerbi_dashboard.png)


![Average review by delivery delay](delay_vs_review.png)
![Monthly revenue](monthly_revenue.png)

**Recommendation:** fix late deliveries in Rio de Janeiro first. It is the second-largest state by revenue, and 12.1% of its orders arrive late, against 6.8% overall.

The full analysis, statistical tests and limits are in [analysis.ipynb](analysis.ipynb).

## Project structure

| Path | Purpose |
|---|---|
| `sql/01_clean_views.sql` | Cleaning rules and order-level table |
| `sql/02_analysis.sql` | Business queries (CTEs, window functions, joins) |
| `analysis.ipynb` | Charts, customer segments, statistical tests, conclusions |
| `reports/sales_report.xlsx` | Excel summary with formulas and charts |
| `powerbi/BUILD_DASHBOARD.md` | Data model, DAX measures and layout for the dashboard |

## Run it

```bash
pip install -r requirements.txt
python src/download_data.py
python src/build_database.py
python src/export_reports.py
jupyter notebook analysis.ipynb
```

## Data
[Olist public dataset](https://github.com/olist/work-at-olist-data), MIT licence. Raw files are downloaded by the script and not stored here.
