
/*
=====================================================================
PROJECT   : Financial Performance Diagnosis & Strategic Recommendations
COMPANY   : Shyam Metalics & Energy Ltd
DATABASE  : steel_industry_analysis
FILE      : 02_Data_Quality_and_Validation.sql

PURPOSE:
To validate the completeness, consistency, accuracy and reliability
of financial data stored in the final PostgreSQL fact tables.

DATASETS:
1. Annual Profit & Loss
2. Quarterly Profit & Loss
3. Financial Ratios
4. Balance Sheet
5. Cash Flow

NOTE:
This script contains read-only validation queries.
It does not modify, delete or overwrite any financial records.

EXECUTION STATUS:

All validation queries have been executed.

Record counts, company coverage, duplicate checks,
referential integrity, financial reconciliations and
database structure checks were reviewed.

Known missing values and unusual financial relationships
have been documented for further investigation.
=====================================================================
*/


-- =================================================================
-- SECTION 1: RECORD COUNT VALIDATION
-- =================================================================
/*
OBJECTIVE:
Verify that the expected number of records has been transferred
from the staging tables into the final fact tables.

EXPECTED RECORD COUNTS:
Annual P&L       : 102
Quarterly P&L    : 117
Ratios           : 102
Balance Sheet    : 1162
Cash Flow        : 408

CONCEPTS:
COUNT(), UNION ALL
*/

SELECT
    'Annual P&L' AS dataset,
    COUNT(*) AS actual_records,
    102 AS expected_records
FROM fact_annual_pl

UNION ALL

SELECT
    'Quarterly P&L',
    COUNT(*),
    117
FROM fact_quarterly_pl

UNION ALL

SELECT
    'Ratios',
    COUNT(*),
    102
FROM fact_ratios

UNION ALL

SELECT
    'Balance Sheet',
    COUNT(*),
    1162
FROM fact_balance_sheet

UNION ALL

SELECT
    'Cash Flow',
    COUNT(*),
    408
FROM fact_cash_flow;


/*
INTERPRETATION:
Actual record counts should match expected record counts.

A mismatch requires investigation before proceeding with analysis.
*/


-- =================================================================
-- SECTION 2: COMPANY-LEVEL DATA COVERAGE
-- =================================================================
/*
OBJECTIVE:
Verify that all nine companies have the expected financial records
in the five final fact tables.

CONCEPTS:
CTE, LEFT JOIN, GROUP BY, COUNT(DISTINCT)

WHY LEFT JOIN?
It preserves every company from dim_company, even if a company
has no matching records in a particular fact table.
*/

WITH annual_coverage AS
(
    SELECT
        company_id,
        COUNT(DISTINCT financial_year) AS annual_records
    FROM fact_annual_pl
    GROUP BY company_id
),

quarterly_coverage AS
(
    SELECT
        company_id,
        COUNT(DISTINCT quarter) AS quarterly_records
    FROM fact_quarterly_pl
    GROUP BY company_id
),

ratio_coverage AS
(
    SELECT
        company_id,
        COUNT(DISTINCT financial_year) AS ratio_records
    FROM fact_ratios
    GROUP BY company_id
),

balance_sheet_coverage AS
(
    SELECT
        company_id,
        COUNT(DISTINCT reporting_date) AS balance_sheet_dates
    FROM fact_balance_sheet
    GROUP BY company_id
),

cash_flow_coverage AS
(
    SELECT
        company_id,
        COUNT(DISTINCT financial_year) AS cash_flow_years
    FROM fact_cash_flow
    GROUP BY company_id
)

SELECT
    c.company_name,

    COALESCE(a.annual_records, 0) AS annual_records,

    COALESCE(q.quarterly_records, 0) AS quarterly_records,

    COALESCE(r.ratio_records, 0) AS ratio_records,

    COALESCE(b.balance_sheet_dates, 0) AS balance_sheet_dates,

    COALESCE(cf.cash_flow_years, 0) AS cash_flow_years

FROM dim_company c

LEFT JOIN annual_coverage a
    ON c.company_id = a.company_id

LEFT JOIN quarterly_coverage q
    ON c.company_id = q.company_id

LEFT JOIN ratio_coverage r
    ON c.company_id = r.company_id

LEFT JOIN balance_sheet_coverage b
    ON c.company_id = b.company_id

LEFT JOIN cash_flow_coverage cf
    ON c.company_id = cf.company_id

ORDER BY c.company_name;


/*
INTERPRETATION:
All nine companies should appear.

Expected coverage:
- Quarterly P&L: 13 quarters per company.
- Annual P&L: 12 years for eight companies and 6 years for Shyam.
- Ratios: 12 years for eight companies and 6 years for Shyam.
- Cash Flow: 12 years for eight companies and 6 years for Shyam.

Balance sheet reporting dates can vary by company.
Do not assume every company has identical date coverage.
*/


-- =================================================================
-- SECTION 3: DUPLICATE RECORD VALIDATION
-- =================================================================
/*
OBJECTIVE:
Identify duplicate company-period combinations.

The final fact tables have primary keys that should prevent
these duplicates. These queries provide an additional validation.

CONCEPTS:
GROUP BY, HAVING, COUNT()
*/


-- 3.1 Duplicate Annual P&L records

SELECT
    company_id,
    financial_year,
    COUNT(*) AS duplicate_count
FROM fact_annual_pl
GROUP BY company_id, financial_year
HAVING COUNT(*) > 1;


-- 3.2 Duplicate Quarterly P&L records

SELECT
    company_id,
    quarter,
    COUNT(*) AS duplicate_count
FROM fact_quarterly_pl
GROUP BY company_id, quarter
HAVING COUNT(*) > 1;


-- 3.3 Duplicate Ratio records

SELECT
    company_id,
    financial_year,
    COUNT(*) AS duplicate_count
FROM fact_ratios
GROUP BY company_id, financial_year
HAVING COUNT(*) > 1;


-- 3.4 Duplicate Balance Sheet records

SELECT
    company_id,
    reporting_date,
    metric,
    COUNT(*) AS duplicate_count
FROM fact_balance_sheet
GROUP BY company_id, reporting_date, metric
HAVING COUNT(*) > 1;


-- 3.5 Duplicate Cash Flow records

SELECT
    company_id,
    financial_year,
    metric,
    COUNT(*) AS duplicate_count
FROM fact_cash_flow
GROUP BY company_id, financial_year, metric
HAVING COUNT(*) > 1;


/*
INTERPRETATION:
All five queries should return zero rows.

If duplicate records are found, investigate the source and
table constraints before making any changes.
*/


-- =================================================================
-- SECTION 4: MISSING VALUE VALIDATION
-- =================================================================
/*
OBJECTIVE:
Identify missing values in important financial fields.

CONCEPTS:
IS NULL, COUNT(), FILTER

IMPORTANT:
A NULL does not always indicate an error.
Some financial values may legitimately be unavailable.
*/


-- 4.1 Annual P&L missing values

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE financial_year IS NULL
    ) AS missing_financial_year,

    COUNT(*) FILTER (
        WHERE sales IS NULL
    ) AS missing_sales,

    COUNT(*) FILTER (
        WHERE expenses IS NULL
    ) AS missing_expenses,

    COUNT(*) FILTER (
        WHERE operating_profit IS NULL
    ) AS missing_operating_profit

FROM fact_annual_pl;


-- 4.2 Quarterly P&L missing values

SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE sales IS NULL) AS missing_sales,
    COUNT(*) FILTER (WHERE expenses IS NULL) AS missing_expenses,
    COUNT(*) FILTER (WHERE operating_profit IS NULL) AS missing_operating_profit,
    COUNT(*) FILTER (WHERE opm_percent IS NULL) AS missing_opm
FROM fact_quarterly_pl;


-- 4.3 Ratio table missing values

SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE debtor_days IS NULL) AS missing_debtor_days,
    COUNT(*) FILTER (WHERE inventory_days IS NULL) AS missing_inventory_days,
    COUNT(*) FILTER (WHERE days_payable IS NULL) AS missing_days_payable,
    COUNT(*) FILTER (WHERE cash_conversion_cycle IS NULL) AS missing_ccc,
    COUNT(*) FILTER (WHERE working_capital_days IS NULL) AS missing_working_capital_days,
    COUNT(*) FILTER (WHERE roce_percent IS NULL) AS missing_roce
FROM fact_ratios;


-- 4.4 Balance Sheet missing values

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE reporting_date IS NULL
    ) AS missing_reporting_date,

    COUNT(*) FILTER (
        WHERE metric IS NULL
    ) AS missing_metric,

    COUNT(*) FILTER (
        WHERE value IS NULL
    ) AS missing_value

FROM fact_balance_sheet;


-- 4.5 Cash Flow missing values

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE financial_year IS NULL
    ) AS missing_financial_year,

    COUNT(*) FILTER (
        WHERE metric IS NULL
    ) AS missing_metric,

    COUNT(*) FILTER (
        WHERE value IS NULL
    ) AS missing_value

FROM fact_cash_flow;


/*
INTERPRETATION:
Review all missing-value counts.

Known data caveats:
- Shyam Metalics has one missing ROCE value for March 2018.
- Four missing Preference Capital records exist in the
  September 2023 Balance Sheet data.
- Missing values should be preserved unless their source
  can be reliably verified.
*/


-- =================================================================
-- SECTION 5: REFERENTIAL INTEGRITY VALIDATION
-- =================================================================
/*
OBJECTIVE:
Check whether records in fact tables are associated with
valid company records in dim_company.

CONCEPTS:
LEFT JOIN, IS NULL, UNION ALL

NOTE:
Foreign key constraints already exist. This is an additional
verification of company relationships.
*/

SELECT
    'Annual P&L' AS dataset,
    COUNT(*) AS unmatched_records
FROM fact_annual_pl f
LEFT JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_id IS NULL

UNION ALL

SELECT
    'Quarterly P&L',
    COUNT(*)
FROM fact_quarterly_pl f
LEFT JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_id IS NULL

UNION ALL

SELECT
    'Ratios',
    COUNT(*)
FROM fact_ratios f
LEFT JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_id IS NULL

UNION ALL

SELECT
    'Balance Sheet',
    COUNT(*)
FROM fact_balance_sheet f
LEFT JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_id IS NULL

UNION ALL

SELECT
    'Cash Flow',
    COUNT(*)
FROM fact_cash_flow f
LEFT JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_id IS NULL;


/*
INTERPRETATION:
All five datasets should show zero unmatched records.
*/


-- =================================================================
-- SECTION 6: PROFIT & LOSS FINANCIAL VALIDATION
-- =================================================================
/*
OBJECTIVE:
Validate the relationship between sales, expenses,
operating profit and operating profit margin.

BUSINESS LOGIC:

Operating Profit = Sales - Expenses

Operating Profit Margin = (Operating Profit / Sales) * 100

CONCEPTS:
Arithmetic operators, NULLIF(), ROUND(), ABS(), CASE WHEN

A tolerance of 1 percentage point is allowed for OPM because
the source margin values are rounded.
*/


-- 6.1 Quarterly Operating Profit validation

SELECT
    c.company_name,
    f.quarter,
    f.sales,
    f.expenses,
    f.operating_profit,

    ROUND(
        (f.sales - f.expenses)::NUMERIC,
        2
    ) AS calculated_operating_profit,

    ROUND(
        ABS(
            f.operating_profit - (f.sales - f.expenses)
        )::NUMERIC,
        2
    ) AS operating_profit_difference,

    CASE
        WHEN f.sales IS NULL
          OR f.expenses IS NULL
          OR f.operating_profit IS NULL
            THEN 'Review: Missing input'

        WHEN ABS(f.operating_profit - (f.sales - f.expenses)) <= 1
            THEN 'Within tolerance'

        ELSE 'Review required'
    END AS validation_status

FROM fact_quarterly_pl f

JOIN dim_company c
    ON f.company_id = c.company_id

ORDER BY c.company_name, f.quarter;


-- 6.2 Quarterly OPM validation

SELECT
    c.company_name,
    f.quarter,
    f.sales,
    f.operating_profit,
    f.opm_percent AS reported_opm,

    ROUND(
        (f.operating_profit / NULLIF(f.sales, 0)) * 100,
        2
    ) AS calculated_opm,

    ROUND(
        ABS(
            f.opm_percent -
            (
                f.operating_profit / NULLIF(f.sales, 0) * 100
            )
        )::NUMERIC,
        2
    ) AS difference,

    CASE
        WHEN f.sales IS NULL OR f.opm_percent IS NULL
            THEN 'Review: Missing input'

        WHEN ABS(
            f.opm_percent -
            (f.operating_profit / NULLIF(f.sales, 0) * 100)
        ) <= 1
            THEN 'Within tolerance'

        ELSE 'Review required'
    END AS validation_status

FROM fact_quarterly_pl f

JOIN dim_company c
    ON f.company_id = c.company_id

ORDER BY c.company_name, f.quarter;

/*
INTERPRETATION:
The calculated operating profit and OPM should broadly
reconcile with the source values.

Differences should be investigated rather than automatically
overwriting the reported values.
*/


-- =================================================================
-- SECTION 7: BALANCE SHEET VALIDATION
-- =================================================================
/*
OBJECTIVE:
Compare Total Assets against Total Liabilities for each company
and reporting date.

CONCEPTS:
FILTER, MAX(), GROUP BY, CASE WHEN, ABS()

NOTE:
The source's Total Liabilities metric is retained as labelled.
It may include equity and reserves.
*/

SELECT
    c.company_name,
    f.reporting_date,

    MAX(f.value) FILTER (
        WHERE f.metric = 'Total Assets'
    ) AS total_assets,

    MAX(f.value) FILTER (
        WHERE f.metric = 'Total Liabilities'
    ) AS total_liabilities,

    ROUND(
        ABS(
            MAX(f.value) FILTER (
                WHERE f.metric = 'Total Assets'
            )
            -
            MAX(f.value) FILTER (
                WHERE f.metric = 'Total Liabilities'
            )
        )::NUMERIC,
        2
    ) AS reconciliation_difference,

    CASE
        WHEN MAX(f.value) FILTER (
            WHERE f.metric = 'Total Assets'
        ) IS NULL
          OR MAX(f.value) FILTER (
            WHERE f.metric = 'Total Liabilities'
        ) IS NULL
            THEN 'Review: Missing balance'

        WHEN ABS(
            MAX(f.value) FILTER (
                WHERE f.metric = 'Total Assets'
            )
            -
            MAX(f.value) FILTER (
                WHERE f.metric = 'Total Liabilities'
            )
        ) <= 1
            THEN 'Balanced within tolerance'

        ELSE 'Review required'
    END AS validation_status

FROM fact_balance_sheet f

JOIN dim_company c
    ON f.company_id = c.company_id

GROUP BY
    c.company_name,
    f.company_id,
    f.reporting_date

ORDER BY
    c.company_name,
    f.reporting_date;


/*
INTERPRETATION:
Total Assets and Total Liabilities should reconcile within
the tolerance of 1 dataset unit.

Any mismatch requires further investigation.
*/


-- =================================================================
-- SECTION 8: CASH FLOW VALIDATION
-- =================================================================
/*
OBJECTIVE:
Check whether the sum of operating, investing and financing
cash flows reconciles with reported Net Cash Flow.

BUSINESS LOGIC:

Net Cash Flow =
Cash from Operating Activity
+ Cash from Investing Activity
+ Cash from Financing Activity

CONCEPTS:
FILTER, MAX(), GROUP BY, arithmetic, ABS(), CASE WHEN

NOTE:
This query uses the source metric labels shown below.
Verify the exact labels using the metric inspection query first.
*/


-- 8.1 Inspect Cash Flow metric labels

SELECT DISTINCT
    metric
FROM fact_cash_flow
ORDER BY metric;


-- 8.2 Cash Flow reconciliation

SELECT
    c.company_name,
    f.financial_year,

    MAX(f.value) FILTER (
        WHERE LOWER(f.metric) = 'cash from operating activity'
    ) AS operating_cash_flow,

    MAX(f.value) FILTER (
        WHERE LOWER(f.metric) = 'cash from investing activity'
    ) AS investing_cash_flow,

    MAX(f.value) FILTER (
        WHERE LOWER(f.metric) = 'cash from financing activity'
    ) AS financing_cash_flow,

    MAX(f.value) FILTER (
        WHERE LOWER(f.metric) = 'net cash flow'
    ) AS reported_net_cash_flow,

    (
        MAX(f.value) FILTER (
            WHERE LOWER(f.metric) = 'cash from operating activity'
        )
        +
        MAX(f.value) FILTER (
            WHERE LOWER(f.metric) = 'cash from investing activity'
        )
        +
        MAX(f.value) FILTER (
            WHERE LOWER(f.metric) = 'cash from financing activity'
        )
    ) AS calculated_net_cash_flow,

    CASE
        WHEN COUNT(*) FILTER (
            WHERE LOWER(f.metric) IN (
                'cash from operating activity',
                'cash from investing activity',
                'cash from financing activity',
                'net cash flow'
            )
        ) < 4
            THEN 'Review: Missing cash flow component'

        WHEN MAX(f.value) FILTER (
            WHERE LOWER(f.metric) = 'net cash flow'
        ) IS NULL
            THEN 'Review: Missing net cash flow'

        WHEN ABS(
            (
                MAX(f.value) FILTER (
                    WHERE LOWER(f.metric) = 'cash from operating activity'
                )
                +
                MAX(f.value) FILTER (
                    WHERE LOWER(f.metric) = 'cash from investing activity'
                )
                +
                MAX(f.value) FILTER (
                    WHERE LOWER(f.metric) = 'cash from financing activity'
                )
            )
            -
            MAX(f.value) FILTER (
                WHERE LOWER(f.metric) = 'net cash flow'
            )
        ) <= 1
            THEN 'Reconciled within tolerance'

        ELSE 'Review required'
    END AS validation_status

FROM fact_cash_flow f

JOIN dim_company c
    ON f.company_id = c.company_id

GROUP BY
    c.company_name,
    f.company_id,
    f.financial_year

ORDER BY
    c.company_name,
    f.financial_year;


/*
INTERPRETATION:
The calculated net cash flow should reconcile with reported
net cash flow within 1 dataset unit.

A difference does not automatically mean the source data is wrong.
Investigate rounding and source definitions.
*/


-- =================================================================
-- SECTION 9: FINANCIAL ANOMALY IDENTIFICATION
-- =================================================================
/*
OBJECTIVE:
Identify unusual quarterly financial values that need
additional investigation.

This section does not classify every unusual value as an error.

KNOWN INVESTIGATION POINT:
Shyam Metalics reported September 2023 net profit of 482
against Profit Before Tax of 133 in the dataset.

This relationship should be flagged for investigation.
No assumption should be made about its cause.

CONCEPTS:
CASE WHEN, WHERE, JOIN, ORDER BY
*/


-- 9.1 Identify quarters where Net Profit exceeds PBT

SELECT
    c.company_name,
    f.quarter,
    f.profit_before_tax,
    f.net_profit,

    CASE
        WHEN f.net_profit > f.profit_before_tax
            THEN 'Investigate: Net Profit exceeds PBT'

        ELSE 'No such anomaly identified'
    END AS investigation_status

FROM fact_quarterly_pl f

JOIN dim_company c
    ON f.company_id = c.company_id

WHERE f.net_profit > f.profit_before_tax

ORDER BY
    c.company_name,
    f.quarter;


/*
INTERPRETATION:
The query flags unusual relationships for investigation.
It does not establish that a reported figure is incorrect.

Check the original source and relevant financial disclosures
before drawing conclusions.
*/


-- =================================================================
-- SECTION 10: DATABASE STRUCTURE INSPECTION
-- =================================================================
/*
OBJECTIVE:
Review the columns and data types of the final fact tables.

CONCEPTS:
information_schema, WHERE, ORDER BY

This helps verify the database structure and understand
the fields available for subsequent SQL analysis.
*/

SELECT
    table_name,
    column_name,
    data_type,
    is_nullable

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

ORDER BY
    table_name,
    ordinal_position;


/*
=====================================================================
END OF FILE 02
=====================================================================

VALIDATION SUMMARY:

The following areas have been covered:

1. Record count validation
2. Company-level data coverage
3. Duplicate record validation
4. Missing value validation
5. Referential integrity validation
6. Profit and Loss financial validation
7. Balance Sheet reconciliation
8. Cash Flow reconciliation
9. Financial anomaly identification
10. Database structure inspection

IMPORTANT DATA CAVEATS:

- Original raw CSV files remain unchanged.
- Missing values are preserved.
- Source financial values are not automatically modified.
- Financial units have not yet been independently verified.
- OPM validation allows a tolerance of 1 percentage point.
- Balance Sheet and Cash Flow reconciliation allow a tolerance
  of 1 dataset unit.
- Unusual financial relationships are flagged for investigation,
  not automatically classified as errors.

/*
EXECUTION FINDINGS:

- All five fact tables match their expected record counts.
- All nine companies have records in the expected datasets.
- No duplicate company-period records were identified.
- No unmatched company references were identified.
- Quarterly P&L and Cash Flow reconciliations passed
  within the defined tolerance.
- Balance Sheet totals reconciled within tolerance.
- Quarterly OPM values reconciled within 1 percentage point.
- One missing ROCE value was retained as NULL.
- Four missing Preference Capital records were retained.
- Five quarterly records where Net Profit exceeds PBT
  were flagged for further investigation.

CONCLUSION:
The database passed the principal structural and financial
validation checks. Known source-data exceptions have been
preserved and documented rather than altered.
*/
