-- Monthly cohort retention analysis
-- Cohort = the calendar month of a customer's first purchase.
-- cohort_index = number of months between the cohort month and the activity month.
USE retail_rfm;

WITH first_purchase AS (
    SELECT
        customer_id,
        DATE_FORMAT(MIN(invoice_date), '%Y-%m-01') AS cohort_month
    FROM transactions
    GROUP BY customer_id
),
activity AS (
    SELECT
        t.customer_id,
        DATE_FORMAT(t.invoice_date, '%Y-%m-01') AS activity_month
    FROM transactions t
    GROUP BY t.customer_id, DATE_FORMAT(t.invoice_date, '%Y-%m-01')
),
cohort_activity AS (
    SELECT
        f.cohort_month,
        a.activity_month,
        TIMESTAMPDIFF(MONTH, f.cohort_month, a.activity_month) AS cohort_index,
        a.customer_id
    FROM activity a
    JOIN first_purchase f ON f.customer_id = a.customer_id
),
cohort_size AS (
    SELECT cohort_month, COUNT(DISTINCT customer_id) AS cohort_customers
    FROM first_purchase
    GROUP BY cohort_month
)
SELECT
    ca.cohort_month,
    cs.cohort_customers,
    ca.cohort_index,
    COUNT(DISTINCT ca.customer_id)                                        AS active_customers,
    ROUND(100 * COUNT(DISTINCT ca.customer_id) / cs.cohort_customers, 1)  AS retention_pct
FROM cohort_activity ca
JOIN cohort_size cs ON cs.cohort_month = ca.cohort_month
GROUP BY ca.cohort_month, cs.cohort_customers, ca.cohort_index
ORDER BY ca.cohort_month, ca.cohort_index;

-- Pivoted view (months 0-6) for a quick retention-curve chart in the dashboard
CREATE OR REPLACE VIEW v_cohort_retention AS
WITH first_purchase AS (
    SELECT customer_id, DATE_FORMAT(MIN(invoice_date), '%Y-%m-01') AS cohort_month
    FROM transactions
    GROUP BY customer_id
),
activity AS (
    SELECT t.customer_id, DATE_FORMAT(t.invoice_date, '%Y-%m-01') AS activity_month
    FROM transactions t
    GROUP BY t.customer_id, DATE_FORMAT(t.invoice_date, '%Y-%m-01')
),
cohort_activity AS (
    SELECT
        f.cohort_month,
        TIMESTAMPDIFF(MONTH, f.cohort_month, a.activity_month) AS cohort_index,
        a.customer_id
    FROM activity a
    JOIN first_purchase f ON f.customer_id = a.customer_id
),
cohort_size AS (
    SELECT cohort_month, COUNT(DISTINCT customer_id) AS cohort_customers
    FROM first_purchase
    GROUP BY cohort_month
)
SELECT
    ca.cohort_month,
    cs.cohort_customers,
    ca.cohort_index,
    ROUND(100 * COUNT(DISTINCT ca.customer_id) / cs.cohort_customers, 1) AS retention_pct
FROM cohort_activity ca
JOIN cohort_size cs ON cs.cohort_month = ca.cohort_month
GROUP BY ca.cohort_month, cs.cohort_customers, ca.cohort_index;
