-- Customer Segmentation & Cohort Retention project
-- Schema for the cleaned Online Retail II transactions table.

CREATE DATABASE IF NOT EXISTS retail_rfm;
USE retail_rfm;

DROP TABLE IF EXISTS transactions;

CREATE TABLE transactions (
    invoice       VARCHAR(20)    NOT NULL,
    stock_code    VARCHAR(20)    NOT NULL,
    description   VARCHAR(255),
    quantity      INT            NOT NULL,
    unit_price    DECIMAL(10, 2) NOT NULL,
    line_total    DECIMAL(12, 2) NOT NULL,
    invoice_date  DATETIME       NOT NULL,
    customer_id   INT            NOT NULL,
    country       VARCHAR(50),
    INDEX idx_customer (customer_id),
    INDEX idx_invoice_date (invoice_date)
);

-- Load with (run from the mysql client, adjust path as needed):
-- LOAD DATA LOCAL INFILE 'data/processed/transactions_clean.csv'
-- INTO TABLE transactions
-- FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
-- LINES TERMINATED BY '\n'
-- IGNORE 1 ROWS
-- (invoice, stock_code, description, quantity, unit_price, line_total, invoice_date, customer_id, country);
