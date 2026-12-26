# Power BI dashboard: build steps

Needs Power BI Desktop (free, Windows). Allow about an hour.

## 1. Load
**Get data > Text/CSV**: load `powerbi/data/fact_orders.csv` and `fact_items.csv`.
In Power Query, check that `order_date` is a Date and that `revenue`, `price` and `review_score` are Decimal Numbers.

## 2. Model
Create a date table (**Modeling > New table**):

```dax
DimDate =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2017, 1, 1 ), DATE ( 2018, 8, 31 ) ),
    "Year", YEAR ( [Date] ),
    "Month", FORMAT ( [Date], "YYYY-MM" )
)
```

Mark it as a date table, then create these relationships:

| From (one) | To (many) | Filter direction |
|---|---|---|
| `DimDate[Date]` | `fact_orders[order_date]` | Single |
| `fact_orders[order_id]` | `fact_items[order_id]` | Single |

## 3. Measures

```dax
Revenue = SUM ( fact_orders[revenue] )
Orders = COUNTROWS ( fact_orders )
Customers = DISTINCTCOUNT ( fact_orders[customer_unique_id] )
Avg Order Value = DIVIDE ( [Revenue], [Orders] )
Avg Review = AVERAGE ( fact_orders[review_score] )
Late % = AVERAGE ( fact_orders[is_late] )
Category Revenue = SUM ( fact_items[price] )
Revenue LY = CALCULATE ( [Revenue], SAMEPERIODLASTYEAR ( DimDate[Date] ) )
YoY % = DIVIDE ( [Revenue] - [Revenue LY], [Revenue LY] )
Repeat Customers =
COUNTROWS ( FILTER ( VALUES ( fact_orders[customer_unique_id] ), [Orders] >= 2 ) )
Repeat % = DIVIDE ( [Repeat Customers], [Customers] )
```

## 4. Pages

**Page 1, Sales:** cards for Revenue, Orders, Avg Order Value and Customers; line chart of Revenue by `DimDate[Month]`; bar chart of Category Revenue by `category` (Top 10 filter).

**Page 2, Delivery and customers:** cards for Avg Review, Late % and Repeat %; bar chart of Late % by `customer_state` (filter: Orders at least 1,000); column chart of Avg Review by `is_late` (filter out blanks).

Add slicers for `Year` and `customer_state` to both pages.

## 5. Check before sharing
With no filters, the cards should show:

| Revenue | Orders | Customers | Avg Order Value | Avg Review | Late % | Repeat % |
|---|---|---|---|---|---|---|
| R$ 13,181,027 | 96,211 | 93,104 | R$ 137.00 | 4.16 | 6.8% | 3.0% |

If Revenue is higher, `fact_items` is probably filtering or multiplying orders: check the relationships.

Save as `powerbi/dashboard.pbix`, export a screenshot to `images/dashboard.png`, and add it to the README.
