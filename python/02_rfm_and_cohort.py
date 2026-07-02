"""
Compute RFM segments and monthly cohort retention directly in pandas.

This mirrors sql/02_rfm_segmentation.sql and sql/03_cohort_retention.sql so the
dashboard can be built from these CSVs even before the data is loaded into MySQL,
and so the SQL results can be cross-checked against an independent implementation.
"""

import pandas as pd
from pathlib import Path

PROCESSED_DIR = Path(__file__).resolve().parent.parent / "data" / "processed"
IN_FILE = PROCESSED_DIR / "transactions_clean.csv"


def compute_rfm(df: pd.DataFrame) -> pd.DataFrame:
    snapshot_date = df["invoice_date"].max() + pd.Timedelta(days=1)

    rfm = df.groupby("customer_id").agg(
        recency_days=("invoice_date", lambda x: (snapshot_date - x.max()).days),
        frequency=("invoice", "nunique"),
        monetary=("line_total", "sum"),
    )

    rfm["r_score"] = pd.qcut(rfm["recency_days"], 5, labels=[5, 4, 3, 2, 1]).astype(int)
    rfm["f_score"] = pd.qcut(rfm["frequency"].rank(method="first"), 5, labels=[1, 2, 3, 4, 5]).astype(int)
    rfm["m_score"] = pd.qcut(rfm["monetary"], 5, labels=[1, 2, 3, 4, 5]).astype(int)
    rfm["rfm_score"] = ((rfm["r_score"] + rfm["f_score"] + rfm["m_score"]) / 3).round(2)

    def label(row):
        r, f, m = row["r_score"], row["f_score"], row["m_score"]
        if r >= 4 and f >= 4 and m >= 4:
            return "Champions"
        if r >= 3 and f >= 4:
            return "Loyal Customers"
        if r >= 4 and f <= 2:
            return "New Customers"
        if r >= 3 and f >= 3 and m >= 3:
            return "Potential Loyalists"
        if r <= 2 and f >= 4 and m >= 4:
            return "At Risk"
        if r <= 2 and f >= 3:
            return "Cannot Lose Them"
        if r <= 2 and f <= 2 and m <= 2:
            return "Hibernating"
        if r <= 2:
            return "Lost"
        return "Needs Attention"

    rfm["segment"] = rfm.apply(label, axis=1)
    return rfm.reset_index()


def compute_cohort_retention(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    df["order_month"] = df["invoice_date"].dt.to_period("M")
    df["cohort_month"] = df.groupby("customer_id")["order_month"].transform("min")

    df["cohort_index"] = (
        (df["order_month"].dt.year - df["cohort_month"].dt.year) * 12
        + (df["order_month"].dt.month - df["cohort_month"].dt.month)
    )

    cohort_data = (
        df.groupby(["cohort_month", "cohort_index"])["customer_id"]
        .nunique()
        .reset_index(name="active_customers")
    )

    cohort_sizes = cohort_data[cohort_data["cohort_index"] == 0][
        ["cohort_month", "active_customers"]
    ].rename(columns={"active_customers": "cohort_customers"})

    cohort_data = cohort_data.merge(cohort_sizes, on="cohort_month")
    cohort_data["retention_pct"] = (
        100 * cohort_data["active_customers"] / cohort_data["cohort_customers"]
    ).round(1)

    cohort_data["cohort_month"] = cohort_data["cohort_month"].astype(str)
    return cohort_data


def main():
    df = pd.read_csv(IN_FILE, parse_dates=["invoice_date"])

    rfm = compute_rfm(df)
    rfm_out = PROCESSED_DIR / "rfm_segments.csv"
    rfm.to_csv(rfm_out, index=False)

    segment_summary = (
        rfm.groupby("segment")
        .agg(customers=("customer_id", "count"), total_revenue=("monetary", "sum"))
        .assign(avg_revenue_per_customer=lambda d: (d["total_revenue"] / d["customers"]).round(2))
        .assign(pct_of_total_revenue=lambda d: (100 * d["total_revenue"] / d["total_revenue"].sum()).round(1))
        .sort_values("total_revenue", ascending=False)
    )
    segment_out = PROCESSED_DIR / "rfm_segment_summary.csv"
    segment_summary.to_csv(segment_out)

    cohort = compute_cohort_retention(df)
    cohort_out = PROCESSED_DIR / "cohort_retention.csv"
    cohort.to_csv(cohort_out, index=False)

    print(f"Wrote {rfm_out} ({len(rfm)} customers)")
    print(f"Wrote {segment_out}")
    print(segment_summary)
    print(f"\nWrote {cohort_out}")


if __name__ == "__main__":
    main()
