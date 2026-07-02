"""
Load the raw UCI Online Retail II workbook, combine both sheets, and clean it
into an analysis-ready transactions table.

Cleaning rules:
- Drop rows with no Customer ID (can't attribute to a customer for RFM/cohorts)
- Drop cancelled orders (Invoice starting with 'C')
- Drop non-positive Quantity or Price (returns/adjustments, data errors)
- Drop rows with missing Description
"""

import pandas as pd
from pathlib import Path

RAW_DIR = Path(__file__).resolve().parent.parent / "data" / "raw"
PROCESSED_DIR = Path(__file__).resolve().parent.parent / "data" / "processed"
PROCESSED_DIR.mkdir(parents=True, exist_ok=True)

SRC = RAW_DIR / "online_retail_II.xlsx"
OUT = PROCESSED_DIR / "transactions_clean.csv"

COLUMN_MAP = {
    "Invoice": "invoice",
    "StockCode": "stock_code",
    "Description": "description",
    "Quantity": "quantity",
    "InvoiceDate": "invoice_date",
    "Price": "unit_price",
    "Customer ID": "customer_id",
    "Country": "country",
}


def load_sheet(xl, sheet_name):
    df = pd.read_excel(xl, sheet_name=sheet_name)
    df = df.rename(columns=COLUMN_MAP)
    return df


def main():
    xl = pd.ExcelFile(SRC)
    frames = [load_sheet(xl, s) for s in xl.sheet_names]
    df = pd.concat(frames, ignore_index=True)

    before = len(df)

    df = df.dropna(subset=["customer_id", "description"])
    df = df[~df["invoice"].astype(str).str.startswith("C")]
    df = df[(df["quantity"] > 0) & (df["unit_price"] > 0)]

    df["customer_id"] = df["customer_id"].astype(int)
    df["line_total"] = df["quantity"] * df["unit_price"]
    df["invoice_date"] = pd.to_datetime(df["invoice_date"])

    df = df[
        [
            "invoice",
            "stock_code",
            "description",
            "quantity",
            "unit_price",
            "line_total",
            "invoice_date",
            "customer_id",
            "country",
        ]
    ]

    df.to_csv(OUT, index=False)

    print(f"Rows before cleaning: {before:,}")
    print(f"Rows after cleaning:  {len(df):,}")
    print(f"Unique customers:     {df['customer_id'].nunique():,}")
    print(f"Date range:           {df['invoice_date'].min()} -> {df['invoice_date'].max()}")
    print(f"Wrote {OUT}")


if __name__ == "__main__":
    main()
