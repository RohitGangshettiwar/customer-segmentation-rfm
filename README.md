# Customer Segmentation & Retention Analysis (RFM + Cohort Analysis)

## Business Problem

A UK-based online retailer wants to know: **who are our most valuable customers,
which ones are slipping away, and how well do we retain customers over time?**
Without this, marketing spend and retention effort get distributed evenly across
customers instead of where they generate the most (or most at-risk) revenue.

This project answers that using **RFM segmentation** (Recency, Frequency, Monetary)
and **monthly cohort retention analysis** on two years of real transaction data.

## Dataset

[UCI Online Retail II](https://archive.ics.uci.edu/dataset/502/online+retail+ii) —
~1.07M transaction line items from a UK-based online gift retailer,
Dec 2009 - Dec 2011. Not pre-cleaned: contains cancellations, returns, missing
customer IDs, and data-entry errors, which the cleaning step below removes.

## Approach

1. **Clean** (`python/01_load_and_clean.py`) — merge both workbook sheets, drop
   rows with no customer ID, drop cancelled orders and non-positive
   quantity/price, compute `line_total`. ~1.07M rows -> ~806K clean rows,
   5,878 customers.
2. **Load** (`sql/01_schema.sql`) — load the cleaned CSV into a MySQL
   `transactions` table.
3. **Segment** (`sql/02_rfm_segmentation.sql`) — compute Recency, Frequency,
   Monetary per customer with window functions, score each into quintiles
   (`NTILE(5)`), and map scores to business-readable segments (Champions,
   Loyal Customers, At Risk, Hibernating, etc.).
4. **Retention** (`sql/03_cohort_retention.sql`) — assign each customer a
   monthly acquisition cohort, then track what % of each cohort is still
   purchasing in each subsequent month.
5. **Cross-check** (`python/02_rfm_and_cohort.py`) — same two analyses
   reimplemented in pandas, independent of the SQL, to validate the results
   and produce dashboard-ready CSVs.
6. **Dashboard** (`dashboard/`) — Power BI / Tableau workbook built on the
   `v_rfm_segments` and `v_cohort_retention` views (or the CSVs directly).
7. **Findings** (`reports/findings.md`) — the business narrative and
   recommendations.

## Project Structure

```
customer-segmentation-rfm/
├── data/
│   ├── raw/                        # original UCI workbook (not committed if large)
│   └── processed/                  # cleaned transactions + RFM/cohort outputs
├── python/
│   ├── 01_load_and_clean.py        # data cleaning
│   └── 02_rfm_and_cohort.py        # RFM + cohort analysis (pandas)
├── sql/
│   ├── 01_schema.sql               # MySQL table definition + load instructions
│   ├── 02_rfm_segmentation.sql     # RFM scoring + segment view
│   └── 03_cohort_retention.sql     # cohort retention query + view
├── dashboard/                      # Power BI / Tableau workbook + screenshots
├── reports/
│   └── findings.md                 # business insights & recommendations
└── README.md
```

## Key Skills Demonstrated

- SQL: CTEs, window functions (`NTILE`, `TIMESTAMPDIFF`), views, aggregation
- Python/pandas: data cleaning on a messy real-world dataset, `qcut`-based
  segmentation, cohort-index calculation
- Analytics: RFM segmentation, cohort retention analysis
- Business translation: turning a segment table into concrete recommendations

## How to Reproduce

```bash
# 0. Get the raw dataset (not committed to the repo — ~44MB)
curl -L -o data/raw/online_retail_ii.zip "https://archive.ics.uci.edu/static/public/502/online+retail+ii.zip"
unzip -o data/raw/online_retail_ii.zip -d data/raw/

# 1. Clean the raw data
python3 python/01_load_and_clean.py

# 2. Compute RFM + cohort retention (pandas path)
python3 python/02_rfm_and_cohort.py

# 3. (Optional) Load into MySQL and run the SQL analysis
mysql -u root -p < sql/01_schema.sql
mysql --local-infile=1 -u root -p retail_rfm -e "
LOAD DATA LOCAL INFILE 'data/processed/transactions_clean.csv'
INTO TABLE transactions
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '\"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(invoice, stock_code, description, quantity, unit_price, line_total, invoice_date, customer_id, country);
"
mysql -u root -p retail_rfm < sql/02_rfm_segmentation.sql
mysql -u root -p retail_rfm < sql/03_cohort_retention.sql
```

## Results (see `reports/findings.md` for full write-up)

- **Champions** (top 22% of customers by RFM score) generate **~68% of total
  revenue** — retention effort should be concentrated here, not spread evenly.
- **At Risk** and **Cannot Lose Them** segments together represent high past
  spend with fading recency — the clearest win-back target for a re-engagement
  campaign.
- Cohort retention drops sharply after month 1 for every acquisition month,
  pointing to a first-90-days onboarding/engagement gap rather than a
  long-term loyalty problem.
