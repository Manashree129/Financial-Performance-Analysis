
-- =============================================================
-- PROJECT: FINANCIAL PERFORMANCE ANALYSIS
-- COMPANY: SHYAM METALICS & ENERGY LTD
-- FILE 6: SQL ANALYTICAL VIEWS
--
-- OBJECTIVE:
-- Create reusable SQL views for financial analysis,
-- peer benchmarking and Power BI reporting.
--
-- DATABASE: steel_industry_analysis
--
-- IMPORTANT:
-- 1. Views do not modify the underlying fact tables.
-- 2. Original source values are preserved.
-- 3. Financial units have not been independently verified.
-- 4. Annual P&L financial_year is TEXT (e.g. 'Mar 2018').
-- 5. Ratios and cash flow financial_year are DATE.
-- =============================================================


-- =============================================================
-- SECTION 0: CHECK COMPANY ID
-- Purpose: Confirm the target company record before creating
-- company-specific analytical views.
-- =============================================================

SELECT
    company_id,
    company_name
FROM dim_company
WHERE company_name = 'Shyam Metalics & Energy Ltd';


-- =============================================================
-- SECTION 1: QUARTERLY PERFORMANCE VIEW
-- View: vw_shyam_quarterly_performance
--
-- Purpose:
-- Present the target company's quarterly financial performance
-- in one reusable dataset.
--
-- Business use:
-- Track revenue, expenses, operating profit and profitability.
-- =============================================================

CREATE OR REPLACE VIEW vw_shyam_quarterly_performance AS
SELECT
    c.company_name,
    q.quarter,
    q.sales,
    q.expenses,
    q.operating_profit,
    q.opm_percent,
    q.other_income,
    q.interest,
    q.depreciation,
    q.profit_before_tax,
    q.tax_percent,
    q.net_profit,
    q.eps_in_rs
FROM fact_quarterly_pl q
JOIN dim_company c
    ON q.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd';


-- Validate View 1

SELECT *
FROM vw_shyam_quarterly_performance
ORDER BY quarter;


-- =============================================================
-- SECTION 2: QUARTERLY GROWTH VIEW
-- View: vw_shyam_quarterly_growth
--
-- Purpose:
-- Calculate quarter-on-quarter and year-on-year changes
-- in revenue and expenses.
--
-- SQL concepts:
-- LAG(), window functions, NULLIF and CASE WHEN.
--
-- Note:
-- Growth rates compare with the immediately preceding quarter
-- and the corresponding quarter one year earlier.
-- =============================================================

CREATE OR REPLACE VIEW vw_shyam_quarterly_growth AS
WITH quarterly_data AS (
    SELECT
        company_name,
        quarter,
        sales,
        expenses,
        operating_profit,
        opm_percent,

        LAG(sales, 1) OVER (
            PARTITION BY company_name
            ORDER BY quarter
        ) AS previous_quarter_sales,

        LAG(expenses, 1) OVER (
            PARTITION BY company_name
            ORDER BY quarter
        ) AS previous_quarter_expenses,

        LAG(sales, 4) OVER (
            PARTITION BY company_name
            ORDER BY quarter
        ) AS previous_year_sales,

        LAG(expenses, 4) OVER (
            PARTITION BY company_name
            ORDER BY quarter
        ) AS previous_year_expenses

    FROM vw_shyam_quarterly_performance
)

SELECT
    company_name,
    quarter,
    sales,
    expenses,
    operating_profit,
    opm_percent,

    ROUND(
        ((sales - previous_quarter_sales) /
        NULLIF(previous_quarter_sales, 0) * 100)::numeric,
        2
    ) AS qoq_sales_growth_percent,

    ROUND(
        ((expenses - previous_quarter_expenses) /
        NULLIF(previous_quarter_expenses, 0) * 100)::numeric,
        2
    ) AS qoq_expense_growth_percent,

    ROUND(
        ((sales - previous_year_sales) /
        NULLIF(previous_year_sales, 0) * 100)::numeric,
        2
    ) AS yoy_sales_growth_percent,

    ROUND(
        ((expenses - previous_year_expenses) /
        NULLIF(previous_year_expenses, 0) * 100)::numeric,
        2
    ) AS yoy_expense_growth_percent,

    previous_quarter_sales,
    previous_year_sales

FROM quarterly_data;


-- Validate View 2

SELECT *
FROM vw_shyam_quarterly_growth
ORDER BY quarter;


-- =============================================================
-- SECTION 3: PEER COMPARISON VIEW
-- View: vw_peer_comparison
--
-- Purpose:
-- Compare all nine companies over the common quarterly
-- comparison period: September 2020 to September 2023.
--
-- Measures:
-- Revenue growth, starting OPM, ending OPM, OPM movement,
-- average OPM and loss-making quarters.
--
-- Note:
-- Revenue growth is an endpoint comparison, not annualised.
-- =============================================================

CREATE OR REPLACE VIEW vw_peer_comparison AS
WITH company_metrics AS (
    SELECT
        c.company_id,
        c.company_name,

        MAX(q.sales) FILTER (
            WHERE q.quarter = DATE '2020-09-01'
        ) AS starting_revenue,

        MAX(q.sales) FILTER (
            WHERE q.quarter = DATE '2023-09-01'
        ) AS ending_revenue,

        MAX(q.opm_percent) FILTER (
            WHERE q.quarter = DATE '2020-09-01'
        ) AS starting_opm,

        MAX(q.opm_percent) FILTER (
            WHERE q.quarter = DATE '2023-09-01'
        ) AS ending_opm,

        ROUND(AVG(q.opm_percent), 2) AS average_opm,

        COUNT(*) FILTER (
            WHERE q.net_profit < 0
        ) AS loss_making_quarters,

        COUNT(q.quarter) AS quarters_available

    FROM dim_company c
    JOIN fact_quarterly_pl q
        ON c.company_id = q.company_id

    WHERE q.quarter BETWEEN
        DATE '2020-09-01' AND DATE '2023-09-01'

    GROUP BY
        c.company_id,
        c.company_name
)

SELECT
    company_id,
    company_name,
    starting_revenue,
    ending_revenue,

    ROUND(
        ((ending_revenue - starting_revenue) /
        NULLIF(starting_revenue, 0) * 100)::numeric,
        2
    ) AS revenue_growth_percent,

    starting_opm,
    ending_opm,

    ending_opm - starting_opm AS opm_change_percentage_points,

    average_opm,
    loss_making_quarters,
    quarters_available,

    RANK() OVER (
        ORDER BY
            ((ending_revenue - starting_revenue) /
            NULLIF(starting_revenue, 0)) DESC
    ) AS revenue_growth_rank,

    RANK() OVER (
        ORDER BY average_opm DESC
    ) AS average_opm_rank

FROM company_metrics;


-- Validate View 3

SELECT *
FROM vw_peer_comparison
ORDER BY revenue_growth_rank;



-- =============================================================
-- SECTION 4: ANNUAL FINANCIAL HEALTH VIEW
-- View: vw_shyam_annual_financial_health
-- =============================================================

CREATE OR REPLACE VIEW vw_shyam_annual_financial_health AS

WITH annual_cash_flow AS (
    SELECT
        f.company_id,

        EXTRACT(YEAR FROM f.financial_year)::integer
            AS financial_year_number,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Operating Activity'
        ) AS operating_cash_flow,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Investing Activity'
        ) AS investing_cash_flow,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Financing Activity'
        ) AS financing_cash_flow,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Net Cash Flow'
        ) AS net_cash_flow

    FROM fact_cash_flow f

    GROUP BY
        f.company_id,
        EXTRACT(YEAR FROM f.financial_year)
)

SELECT
    c.company_name,
    p.financial_year,

    p.sales,
    p.expenses,
    p.operating_profit,
    p.opm_percent,
    p.net_profit,

    r.debtor_days,
    r.inventory_days,
    r.days_payable,
    r.cash_conversion_cycle,
    r.working_capital_days,
    r.roce_percent,

    cf.operating_cash_flow,
    cf.investing_cash_flow,
    cf.financing_cash_flow,
    cf.net_cash_flow

FROM fact_annual_pl p

JOIN dim_company c
    ON p.company_id = c.company_id

LEFT JOIN fact_ratios r
    ON p.company_id = r.company_id
   AND EXTRACT(YEAR FROM r.financial_year)::integer =
       RIGHT(TRIM(p.financial_year), 4)::integer

LEFT JOIN annual_cash_flow cf
    ON p.company_id = cf.company_id
   AND cf.financial_year_number =
       RIGHT(TRIM(p.financial_year), 4)::integer

WHERE c.company_name = 'Shyam Metalics & Energy Ltd';


-- Validate Section 4

SELECT *
FROM vw_shyam_annual_financial_health
ORDER BY financial_year;



-- =============================================================
-- SECTION 5: BALANCE SHEET TREND VIEW
-- View: vw_shyam_balance_sheet_trend
--
-- Purpose:
-- Present important balance sheet indicators over time.
--
-- Measures:
-- Total assets, borrowings, fixed assets, CWIP and reserves.
--
-- Business use:
-- Understand asset growth, borrowing trends and capital
-- work-in-progress movements.
-- =============================================================

CREATE OR REPLACE VIEW vw_shyam_balance_sheet_trend AS
SELECT
    c.company_name,
    b.reporting_date,

    MAX(b.value) FILTER (
        WHERE b.metric = 'Total Assets'
    ) AS total_assets,

    MAX(b.value) FILTER (
        WHERE b.metric = 'Borrowings'
    ) AS borrowings,

    MAX(b.value) FILTER (
        WHERE b.metric = 'Fixed Assets'
    ) AS fixed_assets,

    MAX(b.value) FILTER (
        WHERE b.metric = 'CWIP'
    ) AS capital_work_in_progress,

    MAX(b.value) FILTER (
        WHERE b.metric = 'Reserves'
    ) AS reserves,

    ROUND(
        (
            MAX(b.value) FILTER (
                WHERE b.metric = 'Borrowings'
            ) /
            NULLIF(
                MAX(b.value) FILTER (
                    WHERE b.metric = 'Total Assets'
                ),
                0
            ) * 100
        )::numeric,
        2
    ) AS borrowings_as_percent_of_assets,

    ROUND(
        (
            MAX(b.value) FILTER (
                WHERE b.metric = 'CWIP'
            ) /
            NULLIF(
                MAX(b.value) FILTER (
                    WHERE b.metric = 'Fixed Assets'
                ),
                0
            ) * 100
        )::numeric,
        2
    ) AS cwip_as_percent_of_fixed_assets

FROM fact_balance_sheet b

JOIN dim_company c
    ON b.company_id = c.company_id

WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

GROUP BY
    c.company_name,
    b.reporting_date;


-- Validate View 5

SELECT *
FROM vw_shyam_balance_sheet_trend
ORDER BY reporting_date;


-- =============================================================
-- SECTION 6: INDUSTRY PERFORMANCE SUMMARY VIEW
-- View: vw_steel_industry_performance_summary
--
-- Purpose:
-- Create a compact company-level dataset for comparing
-- quarterly financial performance across all nine companies.
--
-- Measures:
-- Revenue, expenses, operating profit, average OPM,
-- minimum OPM, maximum OPM and net-loss quarters.
--
-- Period:
-- September 2020 to September 2023.
-- =============================================================

CREATE OR REPLACE VIEW vw_steel_industry_performance_summary AS
SELECT
    c.company_id,
    c.company_name,

    COUNT(q.quarter) AS quarters_available,

    SUM(q.sales) AS total_revenue,
    SUM(q.expenses) AS total_expenses,
    SUM(q.operating_profit) AS total_operating_profit,

    ROUND(AVG(q.opm_percent), 2) AS average_opm,

    MIN(q.opm_percent) AS minimum_opm,
    MAX(q.opm_percent) AS maximum_opm,

    COUNT(*) FILTER (
        WHERE q.net_profit < 0
    ) AS loss_making_quarters,

    COUNT(*) FILTER (
        WHERE q.opm_percent < 10
    ) AS quarters_below_10_percent_opm

FROM dim_company c

JOIN fact_quarterly_pl q
    ON c.company_id = q.company_id

WHERE q.quarter BETWEEN
    DATE '2020-09-01' AND DATE '2023-09-01'

GROUP BY
    c.company_id,
    c.company_name;


-- Validate View 6

SELECT *
FROM vw_steel_industry_performance_summary
ORDER BY average_opm DESC;


-- =============================================================
-- SECTION 7: VIEW VALIDATION
-- Purpose:
-- Verify that all six views exist and return the expected
-- number of records.
-- =============================================================

-- 7.1 Check whether all views exist

SELECT
    table_schema,
    table_name
FROM information_schema.views
WHERE table_schema = 'public'
AND table_name IN (
    'vw_shyam_quarterly_performance',
    'vw_shyam_quarterly_growth',
    'vw_peer_comparison',
    'vw_shyam_annual_financial_health',
    'vw_shyam_balance_sheet_trend',
    'vw_steel_industry_performance_summary'
)
ORDER BY table_name;


-- 7.2 Check row counts

SELECT
    'Quarterly Performance' AS view_name,
    COUNT(*) AS record_count
FROM vw_shyam_quarterly_performance

UNION ALL

SELECT
    'Quarterly Growth',
    COUNT(*)
FROM vw_shyam_quarterly_growth

UNION ALL

SELECT
    'Peer Comparison',
    COUNT(*)
FROM vw_peer_comparison

UNION ALL

SELECT
    'Annual Financial Health',
    COUNT(*)
FROM vw_shyam_annual_financial_health

UNION ALL

SELECT
    'Balance Sheet Trend',
    COUNT(*)
FROM vw_shyam_balance_sheet_trend

UNION ALL

SELECT
    'Industry Performance Summary',
    COUNT(*)
FROM vw_steel_industry_performance_summary;


-- 7.3 Check quarterly target-company records

SELECT
    COUNT(*) AS quarterly_records,
    MIN(quarter) AS first_quarter,
    MAX(quarter) AS last_quarter
FROM vw_shyam_quarterly_performance;


-- 7.4 Check peer coverage

SELECT
    COUNT(*) AS companies_in_peer_view,
    SUM(quarters_available) AS total_quarterly_records
FROM vw_peer_comparison;


-- 7.5 Check annual financial health records

SELECT
    COUNT(*) AS annual_records,
    COUNT(roce_percent) AS available_roce_records,
    COUNT(operating_cash_flow) AS available_cash_flow_records
FROM vw_shyam_annual_financial_health;


-- 7.6 Check balance sheet coverage

SELECT
    COUNT(*) AS reporting_periods,
    MIN(reporting_date) AS first_reporting_date,
    MAX(reporting_date) AS last_reporting_date
FROM vw_shyam_balance_sheet_trend;


-- =============================================================
-- END OF FILE 6
-- =============================================================
