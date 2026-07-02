-- RFM (Recency, Frequency, Monetary) customer segmentation
-- Requires MySQL 8+ (window functions / CTEs)
USE retail_rfm;

WITH snapshot AS (
    SELECT DATE_ADD(MAX(invoice_date), INTERVAL 1 DAY) AS snapshot_date
    FROM transactions
),
customer_metrics AS (
    SELECT
        t.customer_id,
        DATEDIFF((SELECT snapshot_date FROM snapshot), MAX(t.invoice_date)) AS recency_days,
        COUNT(DISTINCT t.invoice)                                          AS frequency,
        SUM(t.line_total)                                                  AS monetary
    FROM transactions t
    GROUP BY t.customer_id
),
scored AS (
    SELECT
        customer_id,
        recency_days,
        frequency,
        monetary,
        -- lower recency is better -> highest score for most recent (NTILE 5..1)
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score
    FROM customer_metrics
),
segmented AS (
    SELECT
        *,
        CONCAT(r_score, f_score, m_score) AS rfm_cell,
        ROUND((r_score + f_score + m_score) / 3, 2) AS rfm_score
    FROM scored
)
SELECT
    customer_id,
    recency_days,
    frequency,
    monetary,
    r_score, f_score, m_score,
    rfm_cell,
    rfm_score,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 4                  THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'New Customers'
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3  THEN 'Potential Loyalists'
        WHEN r_score <= 2 AND f_score >= 4 AND m_score >= 4  THEN 'At Risk'
        WHEN r_score <= 2 AND f_score >= 3                  THEN 'Cannot Lose Them'
        WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2  THEN 'Hibernating'
        WHEN r_score <= 2                                   THEN 'Lost'
        ELSE 'Needs Attention'
    END AS segment
FROM segmented
ORDER BY rfm_score DESC;

-- Segment-level summary for the dashboard / report
-- (save as a view so BI tools can query it directly)
CREATE OR REPLACE VIEW v_rfm_segments AS
WITH snapshot AS (
    SELECT DATE_ADD(MAX(invoice_date), INTERVAL 1 DAY) AS snapshot_date
    FROM transactions
),
customer_metrics AS (
    SELECT
        t.customer_id,
        DATEDIFF((SELECT snapshot_date FROM snapshot), MAX(t.invoice_date)) AS recency_days,
        COUNT(DISTINCT t.invoice)                                          AS frequency,
        SUM(t.line_total)                                                  AS monetary
    FROM transactions t
    GROUP BY t.customer_id
),
scored AS (
    SELECT
        customer_id, recency_days, frequency, monetary,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score
    FROM customer_metrics
)
SELECT
    customer_id, recency_days, frequency, monetary, r_score, f_score, m_score,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 4                  THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'New Customers'
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3  THEN 'Potential Loyalists'
        WHEN r_score <= 2 AND f_score >= 4 AND m_score >= 4  THEN 'At Risk'
        WHEN r_score <= 2 AND f_score >= 3                  THEN 'Cannot Lose Them'
        WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2  THEN 'Hibernating'
        WHEN r_score <= 2                                   THEN 'Lost'
        ELSE 'Needs Attention'
    END AS segment
FROM scored;

-- Business-facing rollup: revenue and headcount by segment
SELECT
    segment,
    COUNT(*)                          AS customers,
    ROUND(SUM(monetary), 2)           AS total_revenue,
    ROUND(AVG(monetary), 2)           AS avg_revenue_per_customer,
    ROUND(100 * SUM(monetary) / (SELECT SUM(monetary) FROM v_rfm_segments), 1) AS pct_of_total_revenue
FROM v_rfm_segments
GROUP BY segment
ORDER BY total_revenue DESC;
