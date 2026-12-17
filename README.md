# SQL Business Intelligence & Revenue Analytics
### Portfolio Project 02 | Data Analytics Portfolio

**Turning synthetic retail transactions into business insights using PostgreSQL.**
## Power BI Dashboard

![Power BI Dashboard](dashboard.png)
## Project overview
This project demonstrates an end-to-end SQL analytics workflow: relational database design, synthetic data generation, data-quality validation, business KPI analysis, advanced SQL, and a reusable analytical view.

The scenario represents an international retail business operating across several regions and sales channels.

## Business questions
1. Which products generate the highest revenue and profit?
2. Which regions contribute most to business performance?
3. How does revenue change month over month?
4. Which sales channels generate the most revenue?
5. Who are the highest-value customers by revenue?
6. What share of customers make repeat purchases?
7. Are there data-quality issues that could affect reporting?

## Technical skills demonstrated
- PostgreSQL and relational database design
- Primary keys and foreign keys
- JOINs, aggregations, CASE expressions and FILTER
- Common Table Expressions (CTEs)
- Window functions: `LAG`, `DENSE_RANK`, and running totals
- Data-quality and referential-integrity checks
- Business KPIs and analytical SQL views

## Database schema
| Table | Purpose |
|---|---|
| `customers` | Customer segment and signup date |
| `products` | Product category, list price and unit cost |
| `sales_orders` | Order date, customer, region and channel |
| `order_items` | Product quantities, prices, costs and discounts |

## Repository structure
```text
sql-business-intelligence-revenue-analytics/
├── README.md
├── sql/
│   ├── 01_setup_and_generate_data.sql
│   └── 02_business_analysis.sql
└── screenshots/
    └── README.md
```

## How to run
1. Install PostgreSQL and open pgAdmin 4 (or another PostgreSQL client).
2. Create a database, for example `portfolio_db`.
3. Open Query Tool connected to that database.
4. Run `sql/01_setup_and_generate_data.sql` first.
5. Run `sql/02_business_analysis.sql`.
6. Review the result grids and save selected screenshots in `screenshots/`.

The scripts create a schema named `retail_analytics`. The setup script creates four tables and inserts 100 customers, 8 products, 500 orders and 1,000 order-item rows.

## Dataset disclaimer
**This project uses synthetically generated retail transaction data designed to simulate realistic business scenarios. No real customer or company data is used.**

## Important metric definitions
- **Revenue:** quantity × unit price × (1 − discount rate)
- **Profit:** quantity × (discounted unit price − unit cost)
- **Profit margin:** total profit ÷ total revenue
- **Customer lifetime revenue:** cumulative revenue attributed to a customer in this dataset. It is a revenue-based proxy, not a forecast of future value.

## Author
Data Analytics Portfolio | PostgreSQL | SQL | Business Intelligence
