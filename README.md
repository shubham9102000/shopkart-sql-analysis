# ShopKart: E-commerce Analytics with SQL (MySQL)

SQL analysis of a **synthetic** e-commerce dataset (Jan 2024 to Dec 2025) covering
data cleaning, business metrics, joins/CTEs and window functions.

## Dataset
| Table | Rows |
|---|---|
| customers | 600 |
| products | 38 |
| orders | 4,000 |
| order_items | 6,922 |
| returns | 525 |

## Skills demonstrated
Data cleaning (NULLs, blanks, text standardisation), JOINs, GROUP BY / HAVING,
CTEs, subqueries, NOT EXISTS, conditional aggregation, window functions
(RANK, DENSE_RANK, LAG, running totals, moving averages).

## Key findings
- 3,753 non-cancelled orders generated about Rs 3.97 crore in revenue.
- 173 of 600 customers (29%) have never placed an order.
- Cancellation rate is about 6.2% overall, with no meaningful gap between categories.
- Electronics drives about 74% of revenue; Books about 2%.
- Return rates are similar across categories (7.0% to 8.0%).
- 51 of 275 customers who ordered in 2024 did not order in 2025 (about 19%).
- 178 customers bought from all four categories.
- Customers reorder every ~36 days on average.

## Data quality notes
- 22 blank emails and 17 blank ages were converted to NULL.
- 25 inconsistent city spellings standardised to 10 cities.
- Row counts were checked against the source CSVs after import.

## Status
Phases 1 to 4 (Q1 to Q22) complete. Phase 5 (RFM segmentation, cohort retention,
Pareto analysis) in progress.
