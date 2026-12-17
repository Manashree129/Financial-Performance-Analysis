
/*
===============================================================================
PROJECT: Financial Performance Diagnosis & Strategic Recommendations
COMPANY: Shyam Metalics & Energy Ltd.
FILE:    05_Financial_Position_and_Cash_Flow_Analysis.sql

PURPOSE:
Analyse the company's financial position, capital efficiency, working
capital management and cash flow performance.

CENTRAL BUSINESS QUESTIONS:
1. How has the company's asset base changed?
2. How has its borrowing and funding structure changed?
3. Is the company using its assets and capital efficiently?
4. Has working capital efficiency improved or deteriorated?
5. How has Return on Capital Employed (ROCE) changed?
6. Is the company generating sufficient cash from operations?
7. How are investing and financing activities affecting cash flow?
8. What does the combined financial position indicate?

TABLES USED:
1. fact_balance_sheet
2. fact_ratios
3. fact_cash_flow
4. fact_annual_pl
5. dim_company

SQL CONCEPTS:
SELECT, JOIN, WHERE, GROUP BY, CTEs, LAG(), OVER(),
CASE WHEN, FILTER, MAX(), MIN(), AVG(), SUM(),
ROUND(), NULLIF(), conditional aggregation.

DATA PERIOD:
Annual financial data: March 2018 to March 2023 for Shyam Metalics,
where available.

IMPORTANT DATA LIMITATIONS:
- Annual financial information is not available through September 2023.
- Missing source values have been preserved as NULL.
- Financial units have not been independently verified.
- Investing cash flow is not necessarily equivalent to capital expenditure.
- Aggregate balance sheet and cash flow figures do not establish
  the cause of operating margin deterioration.

===============================================================================
*/


-- ============================================================================
-- SECTION 1: BALANCE SHEET TREND ANALYSIS
-- ============================================================================

/*
BUSINESS PURPOSE:
Understand how the company's financial position and asset base have
changed across the available reporting dates.

BUSINESS QUESTIONS:
1. How have total assets changed?
2. Are fixed assets increasing?
3. Is capital work-in-progress increasing?
4. How have reserves and liabilities changed?
5. Is the company expanding its asset base?

WHY THIS ANALYSIS?
An increase in assets may indicate business expansion or changes in the
company's financial structure. We need to understand the asset base before
evaluating capital efficiency.

SQL CONCEPTS:
- JOIN: Connect company details with balance sheet data.
- MAX() FILTER: Convert individual balance sheet metrics into columns.
- GROUP BY: Summarise metrics by reporting date.
- LAG(): Compare the current reporting date with the previous one.
- ROUND(): Present calculated ratios clearly.
- NULLIF(): Prevent division-by-zero errors.

NOTE:
The source contains balance sheet metrics as rows, so conditional
aggregation is used to convert them into a reporting-date summary.
*/

-- QUERY 1.1: Retrieve the company's balance sheet over time.

SELECT
    f.reporting_date,

    MAX(f.value) FILTER (
        WHERE f.metric = 'Borrowings'
    ) AS borrowings,

    MAX(f.value) FILTER (
        WHERE f.metric = 'Total Assets'
    ) AS total_assets,

    MAX(f.value) FILTER (
        WHERE f.metric = 'Fixed Assets'
    ) AS fixed_assets,

    MAX(f.value) FILTER (
        WHERE f.metric = 'CWIP'
    ) AS capital_work_in_progress,

    MAX(f.value) FILTER (
        WHERE f.metric = 'Reserves'
    ) AS reserves,

    MAX(f.value) FILTER (
        WHERE f.metric = 'Other Liabilities'
    ) AS other_liabilities

FROM fact_balance_sheet f
JOIN dim_company c
    ON f.company_id = c.company_id

WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

GROUP BY f.reporting_date
ORDER BY f.reporting_date;


-- QUERY 1.2: Analyse asset growth between reporting dates.

WITH balance_sheet_summary AS (

    SELECT
        f.reporting_date,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Total Assets'
        ) AS total_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Fixed Assets'
        ) AS fixed_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'CWIP'
        ) AS cwip

    FROM fact_balance_sheet f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

    GROUP BY f.reporting_date
),

asset_trends AS (

    SELECT
        *,

        LAG(total_assets) OVER (
            ORDER BY reporting_date
        ) AS previous_total_assets,

        LAG(fixed_assets) OVER (
            ORDER BY reporting_date
        ) AS previous_fixed_assets

    FROM balance_sheet_summary
)

SELECT
    reporting_date,

    total_assets,
    previous_total_assets,

    ROUND(
        (total_assets - previous_total_assets) * 100.0
        / NULLIF(previous_total_assets, 0),
        2
    ) AS total_assets_growth_percent,

    fixed_assets,
    previous_fixed_assets,

    ROUND(
        (fixed_assets - previous_fixed_assets) * 100.0
        / NULLIF(previous_fixed_assets, 0),
        2
    ) AS fixed_assets_growth_percent,

    cwip

FROM asset_trends
ORDER BY reporting_date;


-- QUERY 1.3: Analyse asset composition.

WITH balance_sheet_summary AS (

    SELECT
        f.reporting_date,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Total Assets'
        ) AS total_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Fixed Assets'
        ) AS fixed_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'CWIP'
        ) AS cwip

    FROM fact_balance_sheet f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

    GROUP BY f.reporting_date
)

SELECT
    reporting_date,
    total_assets,
    fixed_assets,
    cwip,

    ROUND(
        fixed_assets * 100.0
        / NULLIF(total_assets, 0),
        2
    ) AS fixed_assets_as_percent_of_total_assets,

    ROUND(
        cwip * 100.0
        / NULLIF(total_assets, 0),
        2
    ) AS cwip_as_percent_of_total_assets

FROM balance_sheet_summary
ORDER BY reporting_date;


/*
EXPECTED BUSINESS OUTPUT:
Understand the change in the company's total asset base and the proportion
represented by fixed assets and capital work-in-progress.

Do not assume that an increase in fixed assets or CWIP automatically
represents productive capacity or successful investment.
*/


-- ============================================================================
-- SECTION 2: BORROWINGS AND FINANCIAL LEVERAGE
-- ============================================================================

/*
BUSINESS PURPOSE:
Understand the company's borrowing position and funding structure.

BUSINESS QUESTIONS:
1. Have borrowings increased or decreased?
2. What proportion of total assets is represented by borrowings?
3. How do borrowings compare with reserves?
4. Has the company's funding structure changed over time?

WHY THIS ANALYSIS?
Borrowings represent one source of business financing. Changes in debt
relative to assets and reserves help assess the company's financial leverage.

SQL CONCEPTS:
- CTEs
- Conditional aggregation
- LAG()
- Ratio calculations
- CASE WHEN
- ROUND() and NULLIF()

IMPORTANT:
Borrowings divided by reserves is a simple analytical comparison.
It should not automatically be described as the official debt-to-equity ratio.
*/


-- QUERY 2.1: Track borrowings and financial position.

WITH balance_sheet_summary AS (

    SELECT
        f.reporting_date,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Borrowings'
        ) AS borrowings,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Total Assets'
        ) AS total_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Reserves'
        ) AS reserves

    FROM fact_balance_sheet f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

    GROUP BY f.reporting_date
)

SELECT
    reporting_date,
    borrowings,
    total_assets,
    reserves,

    ROUND(
        borrowings * 100.0
        / NULLIF(total_assets, 0),
        2
    ) AS borrowings_as_percent_of_assets,

    ROUND(
        borrowings * 100.0
        / NULLIF(reserves, 0),
        2
    ) AS borrowings_to_reserves_percent

FROM balance_sheet_summary
ORDER BY reporting_date;


-- QUERY 2.2: Analyse borrowing changes over time.

WITH balance_sheet_summary AS (

    SELECT
        f.reporting_date,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Borrowings'
        ) AS borrowings

    FROM fact_balance_sheet f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

    GROUP BY f.reporting_date
),

borrowing_trends AS (

    SELECT
        reporting_date,
        borrowings,

        LAG(borrowings) OVER (
            ORDER BY reporting_date
        ) AS previous_borrowings

    FROM balance_sheet_summary
)

SELECT
    reporting_date,
    borrowings,
    previous_borrowings,

    borrowings - previous_borrowings
        AS borrowing_change,

    ROUND(
        (borrowings - previous_borrowings) * 100.0
        / NULLIF(previous_borrowings, 0),
        2
    ) AS borrowing_growth_percent,

    CASE
        WHEN borrowings > previous_borrowings
            THEN 'Borrowings increased'
        WHEN borrowings < previous_borrowings
            THEN 'Borrowings decreased'
        WHEN borrowings = previous_borrowings
            THEN 'No change'
        ELSE 'Not available'
    END AS borrowing_trend

FROM borrowing_trends
ORDER BY reporting_date;


/*
EXPECTED BUSINESS OUTPUT:
Identify whether borrowing levels and borrowing intensity have increased
or decreased.

A borrowing increase alone does not prove financial stress. It should be
considered alongside assets, reserves, cash generation and debt servicing
information.
*/


-- ============================================================================
-- SECTION 3: ASSET COMPOSITION AND CAPITAL INVESTMENT
-- ============================================================================

/*
BUSINESS PURPOSE:
Understand the company's asset composition and the movement in fixed
assets and capital work-in-progress.

BUSINESS QUESTIONS:
1. What percentage of total assets is represented by fixed assets?
2. What percentage is represented by CWIP?
3. How have these proportions changed?
4. Is the company's asset base becoming more fixed-asset intensive?

WHY THIS ANALYSIS?
Asset composition helps us understand the resources committed to the
business and provides context for evaluating capital efficiency.

SQL CONCEPTS:
- Conditional aggregation
- CTEs
- LAG()
- Percentage calculations
- CASE WHEN
- ROUND()

IMPORTANT:
This section examines balance sheet positions. It does not calculate
capital expenditure from cash flow or prove that CWIP was commissioned.
*/


-- QUERY 3.1: Compare fixed assets and CWIP with total assets.

WITH asset_data AS (

    SELECT
        f.reporting_date,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Total Assets'
        ) AS total_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Fixed Assets'
        ) AS fixed_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'CWIP'
        ) AS cwip

    FROM fact_balance_sheet f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

    GROUP BY f.reporting_date
)

SELECT
    reporting_date,
    total_assets,
    fixed_assets,
    cwip,

    ROUND(
        fixed_assets * 100.0
        / NULLIF(total_assets, 0),
        2
    ) AS fixed_asset_share_percent,

    ROUND(
        cwip * 100.0
        / NULLIF(total_assets, 0),
        2
    ) AS cwip_share_percent,

    CASE
        WHEN cwip > fixed_assets
            THEN 'CWIP exceeds fixed assets'
        WHEN cwip IS NOT NULL AND fixed_assets IS NOT NULL
            THEN 'Fixed assets exceed CWIP'
        ELSE 'Insufficient data'
    END AS asset_composition_observation

FROM asset_data
ORDER BY reporting_date;


-- QUERY 3.2: Compare changes in fixed assets and CWIP.

WITH asset_data AS (

    SELECT
        f.reporting_date,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Fixed Assets'
        ) AS fixed_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'CWIP'
        ) AS cwip

    FROM fact_balance_sheet f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

    GROUP BY f.reporting_date
),

asset_changes AS (

    SELECT
        reporting_date,
        fixed_assets,
        cwip,

        LAG(fixed_assets) OVER (
            ORDER BY reporting_date
        ) AS previous_fixed_assets,

        LAG(cwip) OVER (
            ORDER BY reporting_date
        ) AS previous_cwip

    FROM asset_data
)

SELECT
    reporting_date,

    fixed_assets,
    previous_fixed_assets,

    fixed_assets - previous_fixed_assets
        AS fixed_assets_change,

    cwip,
    previous_cwip,

    cwip - previous_cwip
        AS cwip_change

FROM asset_changes
ORDER BY reporting_date;


/*
EXPECTED BUSINESS OUTPUT:
Understand the relative importance of fixed assets and CWIP in the
company's asset base.

Further investigation of project details, commissioning dates and
capital expenditure disclosures would be required before drawing
conclusions about investment productivity.
*/


-- ============================================================================
-- SECTION 4: WORKING CAPITAL EFFICIENCY
-- ============================================================================

/*
BUSINESS PURPOSE:
Evaluate how efficiently the company manages receivables, inventory
and supplier payments.

BUSINESS QUESTIONS:
1. Are debtor days increasing or decreasing?
2. Is inventory being held for longer?
3. Are payable days changing?
4. Is the cash conversion cycle improving?
5. How has working capital days changed?

WHY THIS ANALYSIS?
Working capital efficiency affects how much money is tied up in day-to-day
business operations.

SQL CONCEPTS:
- JOIN
- LAG()
- CTEs
- AVG(), MIN(), MAX()
- CASE WHEN
- ROUND()

METRICS:
Debtor days: Approximate time taken to collect receivables.
Inventory days: Approximate time inventory is held.
Payable days: Approximate time taken to pay suppliers.
Cash conversion cycle: Time between cash paid for operations and cash
received from customers, based on the source's ratio definition.

IMPORTANT:
These values are sourced from the company's reported ratios.
Do not recalculate them using assumptions that are not supported by
the underlying dataset.
*/


-- QUERY 4.1: Retrieve annual working capital ratios.

SELECT
    f.financial_year,
    f.debtor_days,
    f.inventory_days,
    f.days_payable,
    f.cash_conversion_cycle,
    f.working_capital_days
FROM fact_ratios f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
ORDER BY f.financial_year;


-- QUERY 4.2: Compare working capital efficiency year over year.

SELECT
    f.financial_year,
    f.cash_conversion_cycle,

    LAG(f.cash_conversion_cycle) OVER (
        ORDER BY f.financial_year
    ) AS previous_year_ccc,

    f.cash_conversion_cycle
    - LAG(f.cash_conversion_cycle) OVER (
        ORDER BY f.financial_year
    ) AS change_in_ccc,

    f.working_capital_days,

    LAG(f.working_capital_days) OVER (
        ORDER BY f.financial_year
    ) AS previous_year_working_capital_days

FROM fact_ratios f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
ORDER BY f.financial_year;

-- QUERY 4.3: Summarise working capital efficiency.

SELECT
    COUNT(*) AS available_financial_years,
    ROUND(AVG(debtor_days), 2) AS average_debtor_days,
    ROUND(AVG(inventory_days), 2) AS average_inventory_days,
    ROUND(AVG(days_payable), 2) AS average_payable_days,
    ROUND(AVG(cash_conversion_cycle), 2) AS average_cash_conversion_cycle,
    ROUND(AVG(working_capital_days), 2) AS average_working_capital_days,
    MIN(cash_conversion_cycle) AS minimum_cash_conversion_cycle,
    MAX(cash_conversion_cycle) AS maximum_cash_conversion_cycle
FROM fact_ratios f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd';


/*
EXPECTED BUSINESS OUTPUT:
Identify whether working capital efficiency has improved or deteriorated.

PRELIMINARY OBSERVATION:
March 2022 to March 2023:
- Debtor days increased from 13 to 17.
- Inventory days decreased from 119 to 90.
- Payable days decreased from 69 to 62.
- Cash conversion cycle decreased from 63 to 45.
- Working capital days decreased from 68 to 42.

The cash conversion cycle improved over this comparison.
This does not support a broad claim that working capital efficiency
deteriorated during this period.
*/


-- ============================================================================
-- SECTION 5: RETURN ON CAPITAL EMPLOYED (ROCE)
-- ============================================================================

/*
BUSINESS PURPOSE:
Evaluate how effectively the company generates returns from its
capital employed.

BUSINESS QUESTIONS:
1. How has ROCE changed over the available financial years?
2. What is the highest and lowest reported ROCE?
3. Did ROCE decline between March 2022 and March 2023?
4. How does the ROCE trend compare with the operating margin trend?

WHY THIS ANALYSIS?
ROCE is an important measure of capital efficiency. A decline can indicate
that the company is generating lower returns relative to the capital
employed, although the underlying reason requires further investigation.

SQL CONCEPTS:
- LAG()
- CTEs
- CASE WHEN
- AVG(), MIN(), MAX()
- ROUND()

IMPORTANT:
ROCE is taken from the reported ratios table. Do not assume a missing
ROCE value is zero. The missing value should remain NULL.
*/


-- QUERY 5.1: Retrieve annual ROCE.

SELECT
    f.financial_year,
    f.roce_percent
FROM fact_ratios f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
ORDER BY f.financial_year;

-- QUERY 5.2: Analyse annual ROCE changes.

SELECT
    f.financial_year,
    f.roce_percent,

    LAG(f.roce_percent) OVER (
        ORDER BY f.financial_year
    ) AS previous_year_roce,

    ROUND(
        f.roce_percent
        - LAG(f.roce_percent) OVER (
            ORDER BY f.financial_year
        ),
        2
    ) AS roce_change_pp

FROM fact_ratios f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
ORDER BY f.financial_year;


-- QUERY 5.3: Calculate overall ROCE statistics.

SELECT
    COUNT(roce_percent) AS available_roce_records,
    ROUND(AVG(roce_percent), 2) AS average_roce,
    MIN(roce_percent) AS minimum_roce,
    MAX(roce_percent) AS maximum_roce
FROM fact_ratios f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd';


-- QUERY 5.4: Compare annual ROCE and operating profit margin.

SELECT
    r.financial_year,
    r.roce_percent,
    p.opm_percent AS annual_opm_percent
FROM fact_ratios r
JOIN dim_company c
    ON r.company_id = c.company_id
JOIN fact_annual_pl p
    ON r.company_id = p.company_id
   AND r.financial_year =
       TO_DATE('01 ' || p.financial_year, 'DD Mon YYYY')
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
ORDER BY r.financial_year;

/*
EXPECTED BUSINESS OUTPUT:
Understand whether the company's reported return on capital has weakened
and compare its movement with quarterly operating margins.

PRELIMINARY OBSERVATION:
ROCE declined from 44% in March 2022 to 15% in March 2023.

This indicates a substantial deterioration in reported capital returns.
It does not independently establish whether the reason was lower operating
profit, a larger capital base, or another factor.
*/


-- ============================================================================
-- SECTION 6: OPERATING CASH FLOW ANALYSIS
-- ============================================================================

/*
BUSINESS PURPOSE:
Assess the company's ability to generate cash from its core operations.

BUSINESS QUESTIONS:
1. Is operating cash flow positive?
2. How has CFO changed over time?
3. How does operating cash flow compare with net profit?
4. Is accounting profitability accompanied by cash generation?

WHY THIS ANALYSIS?
Profit and cash flow are different measures. A company can report profit
while experiencing changes in cash generated from operations.

SQL CONCEPTS:
- JOIN
- LAG()
- CTEs
- CASE WHEN
- NULLIF()
- ROUND()

IMPORTANT:
CFO is the reported cash flow from operating activities.
The comparison with net profit is an analytical comparison, not a direct
cash conversion reconciliation.
*/


-- QUERY 6.1: Retrieve annual operating cash flow.

SELECT
    f.financial_year,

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
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
GROUP BY f.financial_year
ORDER BY f.financial_year;


-- QUERY 6.2: Analyse operating cash flow trends.

WITH cash_flow_data AS (
    SELECT
        f.company_id,
        f.financial_year,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Operating Activity'
        ) AS operating_cash_flow

    FROM fact_cash_flow f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
    GROUP BY f.company_id, f.financial_year
),

profit_data AS (
    SELECT
        p.company_id,
        TO_DATE('01 ' || p.financial_year, 'DD Mon YYYY')
            AS financial_year,
        p.net_profit
    FROM fact_annual_pl p
    JOIN dim_company c
        ON p.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
)

SELECT
    cf.financial_year,
    cf.operating_cash_flow,
    p.net_profit,

    ROUND(
        cf.operating_cash_flow
        / NULLIF(p.net_profit, 0),
        2
    ) AS operating_cash_flow_to_net_profit

FROM cash_flow_data cf
JOIN profit_data p
    ON cf.company_id = p.company_id
   AND cf.financial_year = p.financial_year
ORDER BY cf.financial_year;

-- QUERY 6.3: Compare operating cash flow with annual net profit.

WITH cash_flow_data AS (
    SELECT
        f.company_id,
        TO_CHAR(f.financial_year, 'Mon YYYY') AS financial_year,
        SUM(f.value) AS operating_cash_flow
    FROM fact_cash_flow f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
      AND f.metric = 'Cash from Operating Activity'
    GROUP BY
        f.company_id,
        f.financial_year
),

profit_data AS (
    SELECT
        p.company_id,
        p.financial_year,
        p.net_profit
    FROM fact_annual_pl p
    JOIN dim_company c
        ON p.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
)

SELECT
    COUNT(*) AS available_financial_years,

    ROUND(AVG(cf.operating_cash_flow), 2)
        AS average_operating_cash_flow,

    ROUND(AVG(p.net_profit), 2)
        AS average_net_profit,

    SUM(cf.operating_cash_flow)
        AS total_operating_cash_flow,

    SUM(p.net_profit)
        AS total_net_profit

FROM cash_flow_data cf
JOIN profit_data p
    ON cf.company_id = p.company_id
   AND cf.financial_year = p.financial_year;
/*
EXPECTED BUSINESS OUTPUT:
Determine whether the company is generating positive cash from operations
and how that compares with its reported net profit.

PRELIMINARY OBSERVATION:
CFO was 1,561 in March 2022 and 1,507 in March 2023.
Both years show substantial positive operating cash flow.

Do not conclude that cash generation is sufficient for all investment
and financing requirements based on CFO alone.
*/


-- ============================================================================
-- SECTION 7: INVESTING AND FINANCING CASH FLOW ANALYSIS
-- ============================================================================

/*
BUSINESS PURPOSE:
Understand how cash is being used for investing activities and how the
company is funding its overall cash requirements.

BUSINESS QUESTIONS:
1. How much cash is generated from operating activities?
2. How much cash is used in investing activities?
3. Is financing activity generating or consuming cash?
4. What is the resulting net cash flow?
5. Are investing outflows larger than operating cash inflows?

WHY THIS ANALYSIS?
The cash flow statement helps us understand how the company allocates
cash and how it finances investment and other activities.

SQL CONCEPTS:
- Conditional aggregation
- SUM()
- GROUP BY
- CTEs
- LAG()
- CASE WHEN
- ROUND()

METRICS:
CFO = Cash Flow from Operating Activities
CFI = Cash Flow from Investing Activities
CFF = Cash Flow from Financing Activities
Net CF = Reported Net Cash Flow

IMPORTANT:
CFI may include acquisitions, asset purchases, investments and other
investing transactions. Do not label the entire CFI amount as capital
expenditure without checking its detailed components.
*/


-- QUERY 7.1: Retrieve the annual cash flow statement summary.

SELECT
    f.financial_year,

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
JOIN dim_company c
    ON f.company_id = c.company_id

WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

GROUP BY f.financial_year
ORDER BY f.financial_year;


-- QUERY 7.2: Analyse cash flow composition and investing outflows.

SELECT
    f.financial_year,

    SUM(f.value) FILTER (
        WHERE f.metric = 'Cash from Operating Activity'
    ) AS operating_cash_flow,

    SUM(f.value) FILTER (
        WHERE f.metric = 'Cash from Investing Activity'
    ) AS investing_cash_flow,

    CASE
        WHEN SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Operating Activity'
        ) > 0
        THEN ROUND(
            ABS(
                SUM(f.value) FILTER (
                    WHERE f.metric = 'Cash from Investing Activity'
                )
            ) * 100.0
            /
            SUM(f.value) FILTER (
                WHERE f.metric = 'Cash from Operating Activity'
            ),
            2
        )
        ELSE NULL
    END AS investing_outflow_as_percent_of_operating_cash_flow

FROM fact_cash_flow f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
GROUP BY f.financial_year
ORDER BY f.financial_year;

-- QUERY 7.3: Examine year-on-year cash flow movements.

WITH cash_flow_summary AS (
    SELECT
        f.financial_year,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Operating Activity'
        ) AS cfo,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Investing Activity'
        ) AS cfi,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Financing Activity'
        ) AS cff,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Net Cash Flow'
        ) AS net_cf

    FROM fact_cash_flow f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
    GROUP BY f.financial_year
)

SELECT
    financial_year,
    cfo,
    LAG(cfo) OVER (ORDER BY financial_year) AS previous_cfo,
    cfo - LAG(cfo) OVER (ORDER BY financial_year) AS cfo_change,

    cfi,
    LAG(cfi) OVER (ORDER BY financial_year) AS previous_cfi,
    cfi - LAG(cfi) OVER (ORDER BY financial_year) AS cfi_change,

    cff,
    net_cf

FROM cash_flow_summary
ORDER BY financial_year;


/*
EXPECTED BUSINESS OUTPUT:
Understand whether investing outflows are being supported by operating
cash flow and how financing activities contribute to net cash movement.

PRELIMINARY OBSERVATION:
March 2022:
- CFO: 1,561
- CFI: -1,800
- CFF: 167
- Net CF: -72

March 2023:
- CFO: 1,507
- CFI: -1,955
- CFF: 431
- Net CF: -17

The company reported substantial investing outflows in both years.
The specific nature of these investments must be verified from detailed
cash flow disclosures.
*/


-- ============================================================================
-- SECTION 8: CONSOLIDATED FINANCIAL HEALTH SUMMARY
-- ============================================================================

/*
BUSINESS PURPOSE:
Bring together the company's key financial position, capital efficiency,
working capital and cash flow indicators.

BUSINESS QUESTIONS:
1. What do ROCE and working capital ratios indicate?
2. Is the company generating positive operating cash flow?
3. What is the company's borrowing position?
4. How large are investing outflows relative to CFO?
5. Which financial indicators require further investigation?

WHY THIS ANALYSIS?
Individual ratios can give an incomplete picture.
A consolidated summary helps management understand financial strengths
and areas that may require attention.

SQL CONCEPTS:
- Multiple CTEs
- JOIN
- Conditional aggregation
- CASE WHEN
- ROUND()
- NULLIF()

NOTE:
The annual datasets do not necessarily have identical date coverage.
This summary uses financial year as the joining key and retains missing
values as NULL.
*/


-- QUERY 8.1: Create a consolidated annual financial health summary.

WITH balance_sheet_data AS (
    SELECT
        f.company_id,
        f.reporting_date AS financial_year,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Borrowings'
        ) AS borrowings,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Total Assets'
        ) AS total_assets,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Reserves'
        ) AS reserves

    FROM fact_balance_sheet f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
      AND EXTRACT(MONTH FROM f.reporting_date) = 3
    GROUP BY f.company_id, f.reporting_date
),

ratio_data AS (
    SELECT
        f.company_id,
        f.financial_year,
        f.roce_percent,
        f.debtor_days,
        f.inventory_days,
        f.days_payable,
        f.cash_conversion_cycle,
        f.working_capital_days

    FROM fact_ratios f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
),

cash_flow_data AS (
    SELECT
        f.company_id,
        f.financial_year,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Operating Activity'
        ) AS cfo,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Investing Activity'
        ) AS cfi,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Cash from Financing Activity'
        ) AS cff,

        SUM(f.value) FILTER (
            WHERE f.metric = 'Net Cash Flow'
        ) AS net_cf

    FROM fact_cash_flow f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
    GROUP BY f.company_id, f.financial_year
),

annual_profit_data AS (
    SELECT
        p.company_id,

        TO_DATE('01 ' || p.financial_year, 'DD Mon YYYY')
            AS financial_year,

        p.sales,
        p.operating_profit,
        p.opm_percent,
        p.net_profit

    FROM fact_annual_pl p
    JOIN dim_company c
        ON p.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
)

SELECT
    b.financial_year,

    p.sales,
    p.operating_profit,
    p.opm_percent,
    p.net_profit,

    b.total_assets,
    b.borrowings,
    b.reserves,

    ROUND(
        b.borrowings * 100.0
        / NULLIF(b.total_assets, 0),
        2
    ) AS borrowings_as_percent_of_assets,

    r.roce_percent,
    r.debtor_days,
    r.inventory_days,
    r.days_payable,
    r.cash_conversion_cycle,
    r.working_capital_days,

    cf.cfo,
    cf.cfi,
    cf.cff,
    cf.net_cf

FROM balance_sheet_data b

LEFT JOIN ratio_data r
    ON b.company_id = r.company_id
   AND b.financial_year = r.financial_year

LEFT JOIN cash_flow_data cf
    ON b.company_id = cf.company_id
   AND b.financial_year = cf.financial_year

LEFT JOIN annual_profit_data p
    ON b.company_id = p.company_id
   AND b.financial_year = p.financial_year

ORDER BY b.financial_year;

-- QUERY 8.2: Generate a financial health observation summary.

WITH balance_sheet_data AS (

    SELECT
        f.financial_year,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Borrowings'
        ) AS borrowings,

        MAX(f.value) FILTER (
            WHERE f.metric = 'Total Assets'
        ) AS total_assets

    FROM fact_balance_sheet f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

    GROUP BY f.financial_year
),

ratio_data AS (

    SELECT
        f.financial_year,
        f.roce,
        f.cash_conversion_cycle

    FROM fact_ratios f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
),

cash_flow_data AS (

    SELECT
        f.financial_year,

        SUM(f.value) FILTER (
            WHERE f.metric = 'CFO'
        ) AS cfo,

        SUM(f.value) FILTER (
            WHERE f.metric = 'CFI'
        ) AS cfi

    FROM fact_cash_flow f
    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'

    GROUP BY f.financial_year
),

financial_health AS (

    SELECT
        b.financial_year,
        b.borrowings,
        b.total_assets,
        r.roce,
        r.cash_conversion_cycle,
        cf.cfo,
        cf.cfi

    FROM balance_sheet_data b

    LEFT JOIN ratio_data r
        ON b.financial_year = r.financial_year

    LEFT JOIN cash_flow_data cf
        ON b.financial_year = cf.financial_year
)

SELECT
    financial_year,

    borrowings,
    total_assets,
    roce,
    cash_conversion_cycle,
    cfo,
    cfi,

    CASE
        WHEN cfo < 0
            THEN 'Negative operating cash flow'
        WHEN cfo > 0
            THEN 'Positive operating cash flow'
        ELSE 'Operating cash flow unavailable or zero'
    END AS operating_cash_flow_status,

    CASE
        WHEN roce IS NULL
            THEN 'ROCE unavailable'
        WHEN roce < 10
            THEN 'Lower reported ROCE'
        WHEN roce < 20
            THEN 'Moderate reported ROCE'
        ELSE 'Higher reported ROCE'
    END AS roce_observation,

    CASE
        WHEN cash_conversion_cycle IS NULL
            THEN 'Cash conversion cycle unavailable'
        WHEN cash_conversion_cycle < 0
            THEN 'Negative cash conversion cycle'
        ELSE 'Positive cash conversion cycle'
    END AS working_capital_observation,

    CASE
        WHEN cfi < 0 AND cfo > 0 AND ABS(cfi) > cfo
            THEN 'Investing outflow exceeds CFO'
        WHEN cfi < 0 AND cfo > 0
            THEN 'CFO exceeds investing outflow'
        WHEN cfi IS NULL OR cfo IS NULL
            THEN 'Insufficient cash flow data'
        ELSE 'Review investing and operating cash flows'
    END AS investment_cash_flow_observation

FROM financial_health
ORDER BY financial_year;


/*
===============================================================================
END OF FILE 5
===============================================================================

EXPECTED BUSINESS OUTPUT:

This file should help establish:

1. How the company's asset base and composition changed.
2. How borrowings compare with assets and reserves.
3. Whether fixed assets and CWIP changed materially.
4. Whether working capital efficiency improved or deteriorated.
5. How reported ROCE changed over time.
6. Whether operating activities generated positive cash flow.
7. How investing and financing activities affected net cash flow.
8. Which areas deserve further financial investigation.

PRELIMINARY OBSERVATIONS FROM EARLIER ANALYSIS:

- ROCE declined from 44% in March 2022 to 15% in March 2023.
- Debtor days increased from 13 to 17.
- Inventory days decreased from 119 to 90.
- Payable days decreased from 69 to 62.
- Cash conversion cycle improved from 63 to 45 days.
- Working capital days improved from 68 to 42.
- CFO was positive at 1,561 in March 2022 and 1,507 in March 2023.
- CFI was -1,800 in March 2022 and -1,955 in March 2023.
- Net cash flow was -72 in March 2022 and -17 in March 2023.

These are preliminary observations. Execute and validate all queries before
including them in the final project documentation.

BUSINESS INTERPRETATION:
File 5 provides additional context about financial health and capital
efficiency. It does not independently prove the operational cause of
the operating margin decline.

The final root cause should be based on the combined evidence from:
- Peer comparison
- Quarterly profitability analysis
- Annual financial ratios
- Balance sheet
- Cash flow
- Supplementary company disclosures

===============================================================================
*/

SELECT column_name
FROM information_schema.columns
WHERE table_name = 'fact_ratios'
ORDER BY ordinal_position;

SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'fact_ratios',
      'fact_cash_flow',
      'fact_annual_pl',
      'fact_balance_sheet'
  )
ORDER BY table_name, ordinal_position;

SELECT DISTINCT metric
FROM fact_balance_sheet
ORDER BY metric;

SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'fact_ratios',
      'fact_cash_flow',
      'fact_annual_pl',
      'fact_balance_sheet'
  )
ORDER BY table_name, ordinal_position;

SELECT
    metric,
    COUNT(*) AS record_count,
    SUM(value) AS total_value
FROM fact_cash_flow f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
GROUP BY metric
ORDER BY metric;

SELECT *
FROM fact_ratios f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
ORDER BY f.financial_year;
