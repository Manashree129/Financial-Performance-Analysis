
-- Create company dimension table

CREATE TABLE dim_company (
    company_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    company_folder VARCHAR(150) UNIQUE NOT NULL,
    company_name VARCHAR(150) NOT NULL,
    sector VARCHAR(100),
    bse_code VARCHAR(20),
    nse_symbol VARCHAR(30) UNIQUE
);

-- Insert the 9 steel companies

INSERT INTO dim_company
(company_folder, company_name, sector, bse_code, nse_symbol)
VALUES
('Gallantt Ispat Ltd', 'Gallantt Ispat Ltd.', 'Steel', '532726', 'GALLANTT'),
('Godawari Power _ Ispat Ltd', 'Godawari Power & Ispat Ltd', 'Steel', '532734', 'GPIL'),
('Jindal Steel _ Power Ltd', 'Jindal Steel & Power Ltd', 'Steel', '532286', 'JINDALSTEL'),
('JSW Steel Ltd', 'JSW Steel Ltd', 'Steel', '500228', 'JSWSTEEL'),
('Sarda Energy _ Minerals Ltd', 'Sarda Energy & Minerals Ltd', 'Steel', '504614', 'SARDAEN'),
('Shyam Metalics _ Energy Ltd', 'Shyam Metalics & Energy Ltd', 'Steel', '543299', 'SHYAMMETL'),
('Steel Authority of India Ltd', 'Steel Authority of India Ltd', 'Steel', '500113', 'SAIL'),
('Tata Metaliks Ltd', 'Tata Metaliks Ltd', 'Steel', '513434', 'TATAMETALI'),
('Tata Steel Ltd', 'Tata Steel Ltd', 'Steel', '500470', 'TATASTEEL');

-- Verify inserted records

SELECT * FROM dim_company
ORDER BY company_id;


-- 1. Annual Profit & Loss staging table
CREATE TABLE stg_annual_pl (
    financial_year TEXT,
    sales NUMERIC,
    expenses NUMERIC,
    operating_profit NUMERIC,
    opm_percent NUMERIC,
    other_income NUMERIC,
    interest NUMERIC,
    depreciation NUMERIC,
    profit_before_tax NUMERIC,
    tax_percent NUMERIC,
    net_profit NUMERIC,
    eps_in_rs NUMERIC,
    company TEXT
);

-- 2. Quarterly Profit & Loss staging table
CREATE TABLE stg_quarterly_pl (
    quarter DATE,
    sales NUMERIC,
    expenses NUMERIC,
    operating_profit NUMERIC,
    opm_percent NUMERIC,
    other_income NUMERIC,
    interest NUMERIC,
    depreciation NUMERIC,
    profit_before_tax NUMERIC,
    tax_percent NUMERIC,
    net_profit NUMERIC,
    eps_in_rs NUMERIC,
    company TEXT
);

-- 3. Ratios staging table
CREATE TABLE stg_ratios (
    financial_year DATE,
    debtor_days NUMERIC,
    inventory_days NUMERIC,
    days_payable NUMERIC,
    cash_conversion_cycle NUMERIC,
    working_capital_days NUMERIC,
    roce_percent NUMERIC,
    company TEXT
);

-- 4. Balance Sheet staging table
CREATE TABLE stg_balance_sheet (
    metric TEXT,
    reporting_date DATE,
    value NUMERIC,
    company TEXT
);

-- 5. Cash Flow staging table
CREATE TABLE stg_cash_flow (
    metric TEXT,
    financial_year DATE,
    value NUMERIC,
    company TEXT
);


CREATE TABLE stg_company_basic_info (
    company_folder TEXT,
    company_name TEXT,
    sector TEXT,
    bse TEXT,
    nse TEXT,
    market_cap NUMERIC,
    current_price NUMERIC,
    high_low TEXT,
    stock_p_e NUMERIC,
    book_value NUMERIC,
    dividend_yield NUMERIC,
    roce NUMERIC,
    roe NUMERIC,
    face_value NUMERIC,
    price_to_sales NUMERIC,
    sales_growth NUMERIC,
    sales_growth_3years NUMERIC,
    sales_growth_5years NUMERIC,
    sales_growth_7years NUMERIC,
    sales_growth_10years NUMERIC,
    profit_growth NUMERIC,
    profit_growth_3years NUMERIC,
    profit_growth_5years NUMERIC,
    profit_growth_7years NUMERIC,
    profit_growth_10years NUMERIC,
    eps NUMERIC,
    eps_last_year NUMERIC,
    debt NUMERIC,
    debt_3years_back NUMERIC,
    debt_5years_back NUMERIC,
    debt_7years_back NUMERIC,
    debt_10years_back NUMERIC
);

SELECT *
FROM dim_company
ORDER BY company_id;

SELECT 'Annual P&L' AS dataset, COUNT(*) AS unmatched_rows
FROM stg_annual_pl s
LEFT JOIN dim_company c
    ON s.company = c.company_folder
WHERE c.company_id IS NULL

UNION ALL

SELECT 'Quarterly P&L', COUNT(*)
FROM stg_quarterly_pl s
LEFT JOIN dim_company c
    ON s.company = c.company_folder
WHERE c.company_id IS NULL

UNION ALL

SELECT 'Ratios', COUNT(*)
FROM stg_ratios s
LEFT JOIN dim_company c
    ON s.company = c.company_folder
WHERE c.company_id IS NULL

UNION ALL

SELECT 'Balance Sheet', COUNT(*)
FROM stg_balance_sheet s
LEFT JOIN dim_company c
    ON s.company = c.company_folder
WHERE c.company_id IS NULL

UNION ALL

SELECT 'Cash Flow', COUNT(*)
FROM stg_cash_flow s
LEFT JOIN dim_company c
    ON s.company = c.company_folder
WHERE c.company_id IS NULL

UNION ALL

SELECT 'Company Basic Info', COUNT(*)
FROM stg_company_basic_info s
LEFT JOIN dim_company c
    ON s.company_folder = c.company_folder
WHERE c.company_id IS NULL;


CREATE TABLE fact_annual_pl (
    company_id INTEGER REFERENCES dim_company(company_id),
    financial_year TEXT NOT NULL,
    sales NUMERIC,
    expenses NUMERIC,
    operating_profit NUMERIC,
    opm_percent NUMERIC,
    other_income NUMERIC,
    interest NUMERIC,
    depreciation NUMERIC,
    profit_before_tax NUMERIC,
    tax_percent NUMERIC,
    net_profit NUMERIC,
    eps_in_rs NUMERIC,
    PRIMARY KEY (company_id, financial_year)
);

CREATE TABLE fact_quarterly_pl (
    company_id INTEGER REFERENCES dim_company(company_id),
    quarter DATE NOT NULL,
    sales NUMERIC,
    expenses NUMERIC,
    operating_profit NUMERIC,
    opm_percent NUMERIC,
    other_income NUMERIC,
    interest NUMERIC,
    depreciation NUMERIC,
    profit_before_tax NUMERIC,
    tax_percent NUMERIC,
    net_profit NUMERIC,
    eps_in_rs NUMERIC,
    PRIMARY KEY (company_id, quarter)
);

CREATE TABLE fact_ratios (
    company_id INTEGER REFERENCES dim_company(company_id),
    financial_year DATE NOT NULL,
    debtor_days NUMERIC,
    inventory_days NUMERIC,
    days_payable NUMERIC,
    cash_conversion_cycle NUMERIC,
    working_capital_days NUMERIC,
    roce_percent NUMERIC,
    PRIMARY KEY (company_id, financial_year)
);

CREATE TABLE fact_balance_sheet (
    company_id INTEGER REFERENCES dim_company(company_id),
    reporting_date DATE NOT NULL,
    metric TEXT NOT NULL,
    value NUMERIC,
    PRIMARY KEY (company_id, reporting_date, metric)
);

CREATE TABLE fact_cash_flow (
    company_id INTEGER REFERENCES dim_company(company_id),
    financial_year DATE NOT NULL,
    metric TEXT NOT NULL,
    value NUMERIC,
    PRIMARY KEY (company_id, financial_year, metric)
);


INSERT INTO fact_annual_pl
SELECT
    c.company_id,
    s.financial_year,
    s.sales,
    s.expenses,
    s.operating_profit,
    s.opm_percent,
    s.other_income,
    s.interest,
    s.depreciation,
    s.profit_before_tax,
    s.tax_percent,
    s.net_profit,
    s.eps_in_rs
FROM stg_annual_pl s
JOIN dim_company c
    ON s.company = c.company_folder;


INSERT INTO fact_quarterly_pl
SELECT
    c.company_id,
    s.quarter,
    s.sales,
    s.expenses,
    s.operating_profit,
    s.opm_percent,
    s.other_income,
    s.interest,
    s.depreciation,
    s.profit_before_tax,
    s.tax_percent,
    s.net_profit,
    s.eps_in_rs
FROM stg_quarterly_pl s
JOIN dim_company c
    ON s.company = c.company_folder;


INSERT INTO fact_ratios
SELECT
    c.company_id,
    s.financial_year,
    s.debtor_days,
    s.inventory_days,
    s.days_payable,
    s.cash_conversion_cycle,
    s.working_capital_days,
    s.roce_percent
FROM stg_ratios s
JOIN dim_company c
    ON s.company = c.company_folder;


INSERT INTO fact_balance_sheet
SELECT
    c.company_id,
    s.reporting_date,
    s.metric,
    s.value
FROM stg_balance_sheet s
JOIN dim_company c
    ON s.company = c.company_folder;


INSERT INTO fact_cash_flow
SELECT
    c.company_id,
    s.financial_year,
    s.metric,
    s.value
FROM stg_cash_flow s
JOIN dim_company c
    ON s.company = c.company_folder;


SELECT 'Annual P&L' AS dataset, COUNT(*) AS total_rows
FROM fact_annual_pl

UNION ALL

SELECT 'Quarterly P&L', COUNT(*)
FROM fact_quarterly_pl

UNION ALL

SELECT 'Ratios', COUNT(*)
FROM fact_ratios

UNION ALL

SELECT 'Balance Sheet', COUNT(*)
FROM fact_balance_sheet

UNION ALL

SELECT 'Cash Flow', COUNT(*)
FROM fact_cash_flow;


SELECT
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS referenced_table,
    ccu.column_name AS referenced_column
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
    ON tc.constraint_name = kcu.constraint_name
    AND tc.constraint_schema = kcu.constraint_schema
JOIN information_schema.constraint_column_usage ccu
    ON ccu.constraint_name = tc.constraint_name
    AND ccu.constraint_schema = tc.constraint_schema
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'public'
ORDER BY tc.table_name;

SELECT
    table_name,
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'dim_company',
      'fact_annual_pl',
      'fact_quarterly_pl',
      'fact_ratios',
      'fact_balance_sheet',
      'fact_cash_flow'
  )
ORDER BY table_name, ordinal_position;

