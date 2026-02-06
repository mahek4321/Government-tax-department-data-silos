
-- ============================================================================
-- STEP 1: CREATE DATA WAREHOUSE DATABASE
-- ============================================================================

DROP DATABASE IF EXISTS tax_dw;
CREATE DATABASE tax_dw;
USE tax_dw;

-- ============================================================================
-- STEP 2: CREATE OLTP TABLES (SOURCE SYSTEMS - OPERATIONAL DATA)
-- ============================================================================

CREATE TABLE taxpayer_oltp (
    taxpayer_id INT PRIMARY KEY,
    name VARCHAR(100),
    state VARCHAR(50)
);

CREATE TABLE tax_payment_oltp (
    payment_id INT PRIMARY KEY,
    taxpayer_id INT,
    tax_type VARCHAR(50),
    amount DECIMAL(12,2),
    payment_date DATE,
    FOREIGN KEY (taxpayer_id) REFERENCES taxpayer_oltp(taxpayer_id)
);

-- ============================================================================
-- STEP 3: INSERT SAMPLE DATA INTO OLTP TABLES
-- ============================================================================

INSERT INTO taxpayer_oltp (taxpayer_id, name, state) VALUES
(1001, 'Rajesh Kumar', 'Maharashtra'),
(1002, 'Priya Sharma', 'Delhi'),
(1003, 'Amit Patel', 'Gujarat'),
(1004, 'Sunita Singh', 'Uttar Pradesh'),
(1005, 'Vikram Reddy', 'Telangana'),
(1006, 'Anjali Mehta', 'Maharashtra'),
(1007, 'Ravi Krishnan', 'Tamil Nadu'),
(1008, 'Neha Gupta', 'Delhi'),
(1009, 'Suresh Rao', 'Karnataka'),
(1010, 'Kavita Joshi', 'Rajasthan'),
(1011, 'Manoj Verma', 'Madhya Pradesh'),
(1012, 'Deepa Nair', 'Kerala'),
(1013, 'Arun Desai', 'Gujarat'),
(1014, 'Pooja Iyer', 'Tamil Nadu'),
(1015, 'Sanjay Malhotra', 'Punjab');

-- Insert Tax Payment Transactions (30+ transactions across different tax types and dates)
INSERT INTO tax_payment_oltp (payment_id, taxpayer_id, tax_type, amount, payment_date) VALUES
(2001, 1001, 'Income Tax', 50000.00, '2024-01-15'),
(2002, 1002, 'Income Tax', 75000.00, '2024-01-20'),
(2003, 1003, 'Income Tax', 60000.00, '2024-02-10'),
(2004, 1004, 'Income Tax', 45000.00, '2024-02-15'),
(2005, 1005, 'Income Tax', 80000.00, '2024-03-05'),
(2006, 1006, 'Income Tax', 55000.00, '2024-03-12'),
(2007, 1007, 'Income Tax', 70000.00, '2024-04-08'),
(2008, 1008, 'Income Tax', 65000.00, '2024-04-18'),
(2009, 1009, 'Income Tax', 90000.00, '2024-05-22'),
(2010, 1010, 'Income Tax', 48000.00, '2024-06-10'),
(2011, 1001, 'GST', 25000.00, '2024-01-25'),
(2012, 1003, 'GST', 30000.00, '2024-02-20'),
(2013, 1005, 'GST', 35000.00, '2024-03-15'),
(2014, 1006, 'GST', 28000.00, '2024-03-28'),
(2015, 1007, 'GST', 32000.00, '2024-04-12'),
(2016, 1009, 'GST', 40000.00, '2024-05-18'),
(2017, 1011, 'GST', 27000.00, '2024-06-05'),
(2018, 1013, 'GST', 33000.00, '2024-06-20'),
(2019, 1002, 'Property Tax', 15000.00, '2024-01-30'),
(2020, 1004, 'Property Tax', 18000.00, '2024-02-25'),
(2021, 1008, 'Property Tax', 20000.00, '2024-04-22'),
(2022, 1010, 'Property Tax', 16000.00, '2024-06-15'),
(2023, 1011, 'Corporate Tax', 120000.00, '2024-02-05'),
(2024, 1012, 'Corporate Tax', 150000.00, '2024-03-10'),
(2025, 1013, 'Corporate Tax', 135000.00, '2024-04-15'),
(2026, 1014, 'Corporate Tax', 140000.00, '2024-05-20'),
(2027, 1015, 'Corporate Tax', 125000.00, '2024-06-25'),
(2028, 1001, 'Income Tax', 52000.00, '2024-07-10'),
(2029, 1003, 'GST', 31000.00, '2024-07-15'),
(2030, 1005, 'Income Tax', 82000.00, '2024-07-20');

-- ============================================================================
-- STEP 4: CREATE DIMENSION TABLES (STAR SCHEMA)
-- ============================================================================

-- Dimension 1: Taxpayer Dimension (SCD Type 1 - Overwrite)
CREATE TABLE dim_taxpayer (
    taxpayer_key INT AUTO_INCREMENT PRIMARY KEY,
    taxpayer_id INT,
    taxpayer_name VARCHAR(100),
    state VARCHAR(50),
    load_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Dimension 2: Tax Type Dimension (Static Reference Data)
CREATE TABLE dim_tax_type (
    tax_type_key INT AUTO_INCREMENT PRIMARY KEY,
    tax_type_name VARCHAR(50),
    tax_category VARCHAR(50),
    description VARCHAR(200)
);

-- Dimension 3: Time Dimension (Date Hierarchy)
CREATE TABLE dim_time (
    date_key INT PRIMARY KEY,
    full_date DATE,
    day INT,
    month INT,
    quarter INT,
    year INT,
    month_name VARCHAR(20),
    quarter_name VARCHAR(10)
);

-- ============================================================================
-- STEP 5: CREATE FACT TABLE (STAR SCHEMA - CENTER)
-- ============================================================================

-- Fact Table: Tax Collection Facts (Aggregated Metrics)
CREATE TABLE fact_tax_collection (
    fact_id INT AUTO_INCREMENT PRIMARY KEY,
    date_key INT,
    tax_type_key INT,
    taxpayer_key INT,
    total_tax_collected DECIMAL(15,2),
    payment_count INT,
    load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (date_key) REFERENCES dim_time(date_key),
    FOREIGN KEY (tax_type_key) REFERENCES dim_tax_type(tax_type_key),
    FOREIGN KEY (taxpayer_key) REFERENCES dim_taxpayer(taxpayer_key)
);

-- ============================================================================
-- STEP 6: ETL PROCESS - EXTRACT, TRANSFORM, LOAD
-- ============================================================================

-- ----------------------------------------------------------------------------
-- ETL PHASE 1: LOAD DIMENSION TABLES
-- ----------------------------------------------------------------------------

-- Load dim_taxpayer from OLTP
INSERT INTO dim_taxpayer (taxpayer_id, taxpayer_name, state)
SELECT 
    taxpayer_id,
    name,
    state
FROM taxpayer_oltp;

-- Load dim_tax_type (Static Reference Data)
INSERT INTO dim_tax_type (tax_type_name, tax_category, description) VALUES
('Income Tax', 'Direct Tax', 'Tax on individual and business income'),
('GST', 'Indirect Tax', 'Goods and Services Tax on consumption'),
('Property Tax', 'Direct Tax', 'Tax on property ownership'),
('Corporate Tax', 'Direct Tax', 'Tax on corporate profits');

-- Load dim_time (Generate date dimension for 2024)
INSERT INTO dim_time (date_key, full_date, day, month, quarter, year, month_name, quarter_name)
SELECT 
    CAST(DATE_FORMAT(payment_date, '%Y%m%d') AS UNSIGNED) AS date_key,
    payment_date AS full_date,
    DAY(payment_date) AS day,
    MONTH(payment_date) AS month,
    QUARTER(payment_date) AS quarter,
    YEAR(payment_date) AS year,
    DATE_FORMAT(payment_date, '%M') AS month_name,
    CONCAT('Q', QUARTER(payment_date)) AS quarter_name
FROM tax_payment_oltp
GROUP BY payment_date
ORDER BY payment_date;

-- ----------------------------------------------------------------------------
-- ETL PHASE 2: EXTRACT AND TRANSFORM DATA (STAGING VIEW)
-- ----------------------------------------------------------------------------

-- Create a staging view that joins OLTP data and prepares for aggregation
CREATE OR REPLACE VIEW vw_tax_staging AS
SELECT 
    tp.payment_id,
    tp.taxpayer_id,
    tp.tax_type,
    tp.amount,
    tp.payment_date,
    CAST(DATE_FORMAT(tp.payment_date, '%Y%m%d') AS UNSIGNED) AS date_key,
    t.name AS taxpayer_name,
    t.state
FROM tax_payment_oltp tp
INNER JOIN taxpayer_oltp t ON tp.taxpayer_id = t.taxpayer_id;

-- ----------------------------------------------------------------------------
-- ETL PHASE 3: LOAD FACT TABLE (AGGREGATED METRICS)
-- ----------------------------------------------------------------------------

-- Load fact_tax_collection with aggregated data
INSERT INTO fact_tax_collection (date_key, tax_type_key, taxpayer_key, total_tax_collected, payment_count)
SELECT 
    dt.date_key,
    dtt.tax_type_key,
    dtp.taxpayer_key,
    SUM(vts.amount) AS total_tax_collected,
    COUNT(vts.payment_id) AS payment_count
FROM vw_tax_staging vts
INNER JOIN dim_time dt ON vts.date_key = dt.date_key
INNER JOIN dim_tax_type dtt ON vts.tax_type = dtt.tax_type_name
INNER JOIN dim_taxpayer dtp ON vts.taxpayer_id = dtp.taxpayer_id
GROUP BY dt.date_key, dtt.tax_type_key, dtp.taxpayer_key;

-- ============================================================================
-- STEP 7: VERIFICATION QUERIES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- VERIFICATION 1: Check OLTP Source Data
-- ----------------------------------------------------------------------------

SELECT '=== OLTP TAXPAYER DATA ===' AS verification_step;
SELECT * FROM taxpayer_oltp ORDER BY taxpayer_id LIMIT 10;

SELECT '=== OLTP TAX PAYMENT DATA ===' AS verification_step;
SELECT * FROM tax_payment_oltp ORDER BY payment_date, payment_id LIMIT 15;

-- ----------------------------------------------------------------------------
-- VERIFICATION 2: Check Dimension Tables
-- ----------------------------------------------------------------------------

SELECT '=== DIMENSION: TAXPAYER ===' AS verification_step;
SELECT * FROM dim_taxpayer ORDER BY taxpayer_key LIMIT 10;

SELECT '=== DIMENSION: TAX TYPE ===' AS verification_step;
SELECT * FROM dim_tax_type ORDER BY tax_type_key;

SELECT '=== DIMENSION: TIME ===' AS verification_step;
SELECT * FROM dim_time ORDER BY date_key LIMIT 10;

-- ----------------------------------------------------------------------------
-- VERIFICATION 3: Check Staging/Transformation Layer
-- ----------------------------------------------------------------------------

SELECT '=== STAGING VIEW: PRE-AGGREGATION DATA ===' AS verification_step;
SELECT 
    payment_date,
    tax_type,
    taxpayer_name,
    state,
    amount
FROM vw_tax_staging
ORDER BY payment_date, tax_type
LIMIT 15;

-- ----------------------------------------------------------------------------
-- VERIFICATION 4: Check Aggregated Data Before Loading
-- ----------------------------------------------------------------------------

SELECT '=== AGGREGATED DATA (BEFORE FACT LOAD) ===' AS verification_step;
SELECT 
    vts.payment_date,
    vts.tax_type,
    SUM(vts.amount) AS total_collected,
    COUNT(vts.payment_id) AS payment_count
FROM vw_tax_staging vts
GROUP BY vts.payment_date, vts.tax_type
ORDER BY vts.payment_date, vts.tax_type
LIMIT 15;

-- ----------------------------------------------------------------------------
-- VERIFICATION 5: Check Final Fact Table
-- ----------------------------------------------------------------------------

SELECT '=== FACT TABLE: TAX COLLECTION ===' AS verification_step;
SELECT 
    f.fact_id,
    dt.full_date,
    dt.month_name,
    dt.quarter_name,
    dtt.tax_type_name,
    dtp.taxpayer_name,
    dtp.state,
    f.total_tax_collected,
    f.payment_count
FROM fact_tax_collection f
INNER JOIN dim_time dt ON f.date_key = dt.date_key
INNER JOIN dim_tax_type dtt ON f.tax_type_key = dtt.tax_type_key
INNER JOIN dim_taxpayer dtp ON f.taxpayer_key = dtp.taxpayer_key
ORDER BY dt.full_date, dtt.tax_type_name
LIMIT 20;

-- ============================================================================
-- STEP 8: ANALYTICAL QUERIES (BUSINESS INTELLIGENCE)
-- ============================================================================

-- Analytics 1: Total Tax Revenue by Tax Type
SELECT '=== ANALYTICS: REVENUE BY TAX TYPE ===' AS analysis;
SELECT 
    dtt.tax_type_name,
    dtt.tax_category,
    SUM(f.total_tax_collected) AS total_revenue,
    SUM(f.payment_count) AS total_payments,
    AVG(f.total_tax_collected) AS avg_payment_amount
FROM fact_tax_collection f
INNER JOIN dim_tax_type dtt ON f.tax_type_key = dtt.tax_type_key
GROUP BY dtt.tax_type_name, dtt.tax_category
ORDER BY total_revenue DESC;

-- Analytics 2: Monthly Tax Collection Trend
SELECT '=== ANALYTICS: MONTHLY REVENUE TREND ===' AS analysis;
SELECT 
    dt.year,
    dt.month,
    dt.month_name,
    SUM(f.total_tax_collected) AS monthly_revenue,
    SUM(f.payment_count) AS monthly_payments
FROM fact_tax_collection f
INNER JOIN dim_time dt ON f.date_key = dt.date_key
GROUP BY dt.year, dt.month, dt.month_name
ORDER BY dt.year, dt.month;

-- Analytics 3: Top 10 Taxpayers by Revenue Contribution
SELECT '=== ANALYTICS: TOP 10 TAXPAYERS ===' AS analysis;
SELECT 
    dtp.taxpayer_name,
    dtp.state,
    SUM(f.total_tax_collected) AS total_contribution,
    SUM(f.payment_count) AS payment_frequency
FROM fact_tax_collection f
INNER JOIN dim_taxpayer dtp ON f.taxpayer_key = dtp.taxpayer_key
GROUP BY dtp.taxpayer_name, dtp.state
ORDER BY total_contribution DESC
LIMIT 10;

-- Analytics 4: State-wise Tax Collection
SELECT '=== ANALYTICS: STATE-WISE REVENUE ===' AS analysis;
SELECT 
    dtp.state,
    SUM(f.total_tax_collected) AS state_revenue,
    COUNT(DISTINCT dtp.taxpayer_key) AS taxpayer_count,
    SUM(f.payment_count) AS total_payments
FROM fact_tax_collection f
INNER JOIN dim_taxpayer dtp ON f.taxpayer_key = dtp.taxpayer_key
GROUP BY dtp.state
ORDER BY state_revenue DESC;

-- Analytics 5: Quarterly Performance Analysis
SELECT '=== ANALYTICS: QUARTERLY PERFORMANCE ===' AS analysis;
SELECT 
    dt.year,
    dt.quarter_name,
    dtt.tax_type_name,
    SUM(f.total_tax_collected) AS quarterly_revenue
FROM fact_tax_collection f
INNER JOIN dim_time dt ON f.date_key = dt.date_key
INNER JOIN dim_tax_type dtt ON f.tax_type_key = dtt.tax_type_key
GROUP BY dt.year, dt.quarter_name, dtt.tax_type_name
ORDER BY dt.year, dt.quarter, dtt.tax_type_name;

-- ============================================================================
-- END OF TAX DEPARTMENT DATA WAREHOUSE PROJECT
-- ============================================================================
