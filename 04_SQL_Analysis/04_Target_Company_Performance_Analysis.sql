
/*
===============================================================================
PROJECT: Financial Performance Diagnosis & Strategic Recommendations
COMPANY: Shyam Metalics & Energy Ltd.
FILE:    04_Target_Company_Performance_Analysis.sql

PURPOSE:
Analyse Shyam Metalics' quarterly financial performance from September 2020
to September 2023 and investigate the decline in Operating Profit Margin (OPM).

CENTRAL BUSINESS QUESTION:
Why did revenue increase while operating profit grew at a much slower rate,
causing operating profit margin to decline?

ANALYSIS PERIOD:
September 2020 to September 2023 (13 quarters)

TABLES USED:
1. fact_quarterly_pl
2. dim_company

KEY SQL CONCEPTS:
SELECT, JOIN, WHERE, ORDER BY, GROUP BY, CASE WHEN, CTEs,
aggregate functions, LAG(), OVER(), PARTITION BY, NULLIF,
ROUND(), conditional aggregation and window functions.

IMPORTANT:
This dataset contains aggregate expenses. It does not provide a detailed
breakdown of raw materials, power, labour, freight or other cost categories.
Therefore, this analysis identifies financial patterns, not proven
operational root causes.

===============================================================================
*/


-- ============================================================================
-- SECTION 1: QUARTERLY FINANCIAL PERFORMANCE
-- ============================================================================

/*
BUSINESS PURPOSE:
Establish the quarterly financial performance of Shyam Metalics.

We examine:
- Revenue (Sales)
- Total Expenses
- Operating Profit
- Operating Profit Margin
- Other Income
- Interest
- Depreciation
- Profit Before Tax
- Net Profit

WHY?
This provides the baseline for identifying when financial performance
started deteriorating and how the key financial indicators moved.

SQL CONCEPTS:
SELECT, JOIN, WHERE, ORDER BY

EXPECTED OUTPUT:
13 quarterly records, from September 2020 to September 2023.
*/

SELECT
    c.company_name,
    f.quarter,
    f.sales,
    f.expenses,
    f.operating_profit,
    f.opm_percent,
    f.other_income,
    f.interest,
    f.depreciation,
    f.profit_before_tax,
    f.net_profit
FROM fact_quarterly_pl f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
  AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
ORDER BY f.quarter;


-- ============================================================================
-- SECTION 2: QUARTER-ON-QUARTER (QoQ) PERFORMANCE ANALYSIS
-- ============================================================================

/*
BUSINESS PURPOSE:
Understand how revenue, expenses and operating profit changed compared
with the immediately preceding quarter.

KEY QUESTIONS:
1. Were expenses increasing faster than revenue?
2. Which quarters experienced the sharpest deterioration?
3. When did operating profit begin falling significantly?

WHY?
Quarter-on-quarter analysis helps identify short-term changes and the timing
of performance deterioration.

SQL CONCEPTS:
CTE, LAG(), OVER(), window functions, NULLIF(), ROUND()

LAG():
Retrieves the value from the previous row.

NULLIF():
Prevents division-by-zero errors when calculating percentage changes.

NOTE:
Quarter-on-quarter comparisons may be affected by seasonality. They should
be interpreted alongside the year-on-year analysis in Section 3.
*/

WITH quarterly_data AS (
    SELECT
        c.company_name,
        f.quarter,
        f.sales,
        f.expenses,
        f.operating_profit,
        f.opm_percent,

        LAG(f.sales) OVER (
            ORDER BY f.quarter
        ) AS previous_sales,

        LAG(f.expenses) OVER (
            ORDER BY f.quarter
        ) AS previous_expenses,

        LAG(f.operating_profit) OVER (
            ORDER BY f.quarter
        ) AS previous_operating_profit,

        LAG(f.opm_percent) OVER (
            ORDER BY f.quarter
        ) AS previous_opm

    FROM fact_quarterly_pl f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
      AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
)

SELECT
    quarter,

    sales,
    previous_sales,

    ROUND(
        ((sales - previous_sales) * 100.0)
        / NULLIF(previous_sales, 0),
        2
    ) AS sales_qoq_growth_percent,

    expenses,
    previous_expenses,

    ROUND(
        ((expenses - previous_expenses) * 100.0)
        / NULLIF(previous_expenses, 0),
        2
    ) AS expenses_qoq_growth_percent,

    operating_profit,
    previous_operating_profit,

    ROUND(
        ((operating_profit - previous_operating_profit) * 100.0)
        / NULLIF(previous_operating_profit, 0),
        2
    ) AS operating_profit_qoq_growth_percent,

    opm_percent,
    previous_opm,

    ROUND(
        opm_percent - previous_opm,
        2
    ) AS opm_change_percentage_points

FROM quarterly_data
ORDER BY quarter;


-- ============================================================================
-- SECTION 3: YEAR-ON-YEAR (YoY) PERFORMANCE ANALYSIS
-- ============================================================================

/*
BUSINESS PURPOSE:
Compare each quarter with the corresponding quarter of the previous year.

KEY QUESTIONS:
1. Did revenue grow compared with the same quarter last year?
2. Did expenses grow faster than revenue?
3. Was the margin decline temporary or sustained?
4. Did the company show signs of recovery?

WHY?
Year-on-year analysis reduces some of the seasonal distortion that can
affect quarter-on-quarter comparisons.

SQL CONCEPTS:
CTE, LAG(offset 4), OVER(), NULLIF(), ROUND()

LAG(..., 4):
Retrieves the value from four quarters earlier, which represents the
corresponding quarter in the previous year.

The first four quarters will have NULL previous-year comparisons.
*/

WITH quarterly_data AS (
    SELECT
        c.company_name,
        f.quarter,
        f.sales,
        f.expenses,
        f.operating_profit,
        f.opm_percent,

        LAG(f.sales, 4) OVER (
            ORDER BY f.quarter
        ) AS previous_year_sales,

        LAG(f.expenses, 4) OVER (
            ORDER BY f.quarter
        ) AS previous_year_expenses,

        LAG(f.operating_profit, 4) OVER (
            ORDER BY f.quarter
        ) AS previous_year_operating_profit,

        LAG(f.opm_percent, 4) OVER (
            ORDER BY f.quarter
        ) AS previous_year_opm

    FROM fact_quarterly_pl f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
      AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
)

SELECT
    quarter,

    sales,
    previous_year_sales,

    ROUND(
        ((sales - previous_year_sales) * 100.0)
        / NULLIF(previous_year_sales, 0),
        2
    ) AS sales_yoy_growth_percent,

    expenses,
    previous_year_expenses,

    ROUND(
        ((expenses - previous_year_expenses) * 100.0)
        / NULLIF(previous_year_expenses, 0),
        2
    ) AS expenses_yoy_growth_percent,

    operating_profit,
    previous_year_operating_profit,

    ROUND(
        ((operating_profit - previous_year_operating_profit) * 100.0)
        / NULLIF(previous_year_operating_profit, 0),
        2
    ) AS operating_profit_yoy_growth_percent,

    opm_percent,
    previous_year_opm,

    ROUND(
        opm_percent - previous_year_opm,
        2
    ) AS opm_change_percentage_points

FROM quarterly_data
ORDER BY quarter;


-- ============================================================================
-- SECTION 4: REVENUE VS EXPENSE ANALYSIS
-- ============================================================================

/*
BUSINESS PURPOSE:
Investigate the relationship between revenue and total expenses.

KEY QUESTIONS:
1. What percentage of revenue is consumed by expenses?
2. How much revenue remains as operating profit?
3. Are expenses increasing faster than sales?
4. How has the expense-to-sales ratio changed over the analysis period?

WHY?
Revenue growth alone does not guarantee improved profitability.
If expenses increase faster than revenue, operating margins can deteriorate.

SQL CONCEPTS:
CTE, calculated columns, ROUND(), CASE WHEN

IMPORTANT:
Expense-to-sales ratio is an aggregate measure. It does not identify
which individual expense category caused the change.
*/

WITH expense_analysis AS (
    SELECT
        c.company_name,
        f.quarter,
        f.sales,
        f.expenses,
        f.operating_profit,
        f.opm_percent,

        ROUND(
            (f.expenses * 100.0)
            / NULLIF(f.sales, 0),
            2
        ) AS expenses_as_percent_of_sales,

        ROUND(
            (f.operating_profit * 100.0)
            / NULLIF(f.sales, 0),
            2
        ) AS calculated_opm

    FROM fact_quarterly_pl f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
      AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
)

SELECT
    quarter,
    sales,
    expenses,
    operating_profit,
    opm_percent,

    expenses_as_percent_of_sales,
    calculated_opm,

    ROUND(
        100.0 - expenses_as_percent_of_sales,
        2
    ) AS operating_profit_as_percent_of_sales,

    CASE
        WHEN expenses_as_percent_of_sales > 85
            THEN 'High expense intensity'
        WHEN expenses_as_percent_of_sales > 75
            THEN 'Moderate expense intensity'
        ELSE 'Lower expense intensity'
    END AS expense_intensity_category

FROM expense_analysis
ORDER BY quarter;


-- ============================================================================
-- SECTION 5: OPERATING PROFIT MARGIN (OPM) DETERIORATION ANALYSIS
-- ============================================================================

/*
BUSINESS PURPOSE:
Identify the timing, extent and persistence of the operating margin decline.

KEY QUESTIONS:
1. What was the highest OPM during the period?
2. What was the lowest OPM?
3. When did the largest quarter-on-quarter margin decline occur?
4. How did the margin change from the first quarter?
5. Did the company show any recovery by September 2023?

WHY?
This section isolates the margin trend and helps identify the period
that requires deeper investigation.

SQL CONCEPTS:
CTEs, MIN(), MAX(), AVG(), FIRST_VALUE(), CASE WHEN, window functions

NOTE:
Margin changes are expressed in percentage points, not percentage growth.
*/

WITH margin_data AS (
    SELECT
        f.quarter,
        f.opm_percent,

        FIRST_VALUE(f.opm_percent) OVER (
            ORDER BY f.quarter
        ) AS starting_opm,

        LAG(f.opm_percent) OVER (
            ORDER BY f.quarter
        ) AS previous_opm

    FROM fact_quarterly_pl f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
      AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
)

SELECT
    quarter,
    opm_percent,
    starting_opm,

    ROUND(
        opm_percent - starting_opm,
        2
    ) AS change_from_start_percentage_points,

    previous_opm,

    ROUND(
        opm_percent - previous_opm,
        2
    ) AS qoq_opm_change_percentage_points,

    CASE
        WHEN opm_percent >= starting_opm
            THEN 'At or above starting margin'
        WHEN opm_percent >= starting_opm - 5
            THEN 'Moderate deterioration'
        ELSE 'Significant deterioration'
    END AS margin_status

FROM margin_data
ORDER BY quarter;


/*
ADDITIONAL SUMMARY:
Calculate overall margin statistics for the 13-quarter period.

This provides:
- Average OPM
- Highest OPM
- Lowest OPM
- Starting OPM
- Ending OPM
- Total percentage-point change
*/

SELECT
    COUNT(*) AS number_of_quarters,

    ROUND(AVG(f.opm_percent), 2) AS average_opm,

    MIN(f.opm_percent) AS minimum_opm,

    MAX(f.opm_percent) AS maximum_opm,

    MAX(f.opm_percent) FILTER (
        WHERE f.quarter = '2020-09-01'
    ) AS starting_opm,

    MAX(f.opm_percent) FILTER (
        WHERE f.quarter = '2023-09-01'
    ) AS ending_opm,

    ROUND(
        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = '2023-09-01'
        )
        -
        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = '2020-09-01'
        ),
        2
    ) AS total_opm_change_percentage_points

FROM fact_quarterly_pl f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
  AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01';


-- ============================================================================
-- SECTION 6: OPERATING PROFIT TO NET PROFIT ANALYSIS
-- ============================================================================

/*
BUSINESS PURPOSE:
Examine how operating performance translates into profit before tax
and net profit.

FINANCIAL INDICATORS:
- Operating Profit
- Other Income
- Interest
- Depreciation
- Profit Before Tax
- Net Profit

KEY QUESTIONS:
1. Did operating profit decline alongside net profit?
2. How did interest and depreciation change?
3. Did other income change during the period?
4. Were there differences between operating profit and final reported profit?

WHY?
A company may experience changes in operating profitability and also
experience changes below the operating profit line.

SQL CONCEPTS:
SELECT, JOIN, CASE WHEN, calculated columns, ROUND()

IMPORTANT:
Profit before tax can be affected by other items in addition to the
displayed figures. Do not assume that subtracting interest and
depreciation from operating profit will exactly reconcile to PBT.
*/

SELECT
    f.quarter,

    f.sales,
    f.operating_profit,
    f.opm_percent,

    f.other_income,
    f.interest,
    f.depreciation,

    f.profit_before_tax,
    f.net_profit,

    ROUND(
        f.profit_before_tax - f.operating_profit,
        2
    ) AS pbt_minus_operating_profit,

    CASE
        WHEN f.net_profit > f.profit_before_tax
            THEN 'Net profit exceeds PBT - investigate'
        WHEN f.net_profit < 0
            THEN 'Net loss'
        ELSE 'Net profit positive'
    END AS profitability_observation

FROM fact_quarterly_pl f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
  AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
ORDER BY f.quarter;


-- ============================================================================
-- SECTION 7: QUARTERLY PROFITABILITY AND UNUSUAL OBSERVATIONS
-- ============================================================================

/*
BUSINESS PURPOSE:
Identify loss-making quarters and unusual reported financial relationships.

KEY QUESTIONS:
1. Did the company report an operating profit in every quarter?
2. Did it report a net profit in every quarter?
3. Were there quarters where net profit exceeded profit before tax?
4. How many quarters had OPM below 10%?

WHY?
This helps distinguish margin deterioration from an overall loss-making
situation and identifies records requiring additional investigation.

SQL CONCEPTS:
CASE WHEN, COUNT(), SUM(), conditional aggregation, CTE

IMPORTANT:
A net profit greater than PBT is flagged for investigation. This query
does not establish why it occurred or whether the source is incorrect.
*/

WITH profitability_flags AS (
    SELECT
        f.quarter,
        f.sales,
        f.operating_profit,
        f.opm_percent,
        f.profit_before_tax,
        f.net_profit,

        CASE
            WHEN f.operating_profit < 0 THEN 1
            ELSE 0
        END AS operating_loss_flag,

        CASE
            WHEN f.net_profit < 0 THEN 1
            ELSE 0
        END AS net_loss_flag,

        CASE
            WHEN f.net_profit > f.profit_before_tax THEN 1
            ELSE 0
        END AS net_profit_exceeds_pbt_flag,

        CASE
            WHEN f.opm_percent < 10 THEN 1
            ELSE 0
        END AS low_opm_flag

    FROM fact_quarterly_pl f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
      AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
)

SELECT
    COUNT(*) AS total_quarters,

    SUM(operating_loss_flag) AS operating_loss_quarters,

    SUM(net_loss_flag) AS net_loss_quarters,

    SUM(net_profit_exceeds_pbt_flag)
        AS net_profit_exceeds_pbt_quarters,

    SUM(low_opm_flag) AS quarters_with_opm_below_10_percent,

    ROUND(
        AVG(opm_percent),
        2
    ) AS average_opm,

    ROUND(
        AVG(net_profit),
        2
    ) AS average_net_profit

FROM profitability_flags;


/*
DETAIL RECORDS:
Show the specific quarters that require further investigation.
*/

SELECT
    f.quarter,
    f.operating_profit,
    f.opm_percent,
    f.profit_before_tax,
    f.net_profit,

    CASE
        WHEN f.net_profit > f.profit_before_tax
            THEN 'Investigate: Net profit exceeds PBT'
        WHEN f.net_profit < 0
            THEN 'Net loss reported'
        WHEN f.opm_percent < 10
            THEN 'Low operating margin'
        ELSE 'No selected exception'
    END AS observation

FROM fact_quarterly_pl f
JOIN dim_company c
    ON f.company_id = c.company_id
WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
  AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
  AND (
        f.net_profit > f.profit_before_tax
        OR f.net_profit < 0
        OR f.opm_percent < 10
      )
ORDER BY f.quarter;


-- ============================================================================
-- SECTION 8: FINAL QUARTERLY PERFORMANCE SUMMARY
-- ============================================================================

/*
BUSINESS PURPOSE:
Create a consolidated summary of Shyam Metalics' financial performance
over the complete 13-quarter period.

This query compares the first and last quarters and calculates:
- Revenue growth
- Expense growth
- Operating profit growth
- Starting and ending OPM
- OPM change in percentage points
- Average OPM
- Average expense-to-sales ratio

WHY?
This provides a concise output that can support the final business
diagnosis and executive summary.

SQL CONCEPTS:
CTE, conditional aggregation, ROUND(), NULLIF(), AVG(), MAX(), MIN()

IMPORTANT:
Growth percentages are endpoint comparisons, not annualized growth rates.
*/

WITH company_performance AS (
    SELECT
        f.quarter,
        f.sales,
        f.expenses,
        f.operating_profit,
        f.opm_percent,

        ROUND(
            (f.expenses * 100.0)
            / NULLIF(f.sales, 0),
            2
        ) AS expense_to_sales_percent

    FROM fact_quarterly_pl f
    JOIN dim_company c
        ON f.company_id = c.company_id
    WHERE c.company_name = 'Shyam Metalics & Energy Ltd'
      AND f.quarter BETWEEN '2020-09-01' AND '2023-09-01'
),

summary AS (
    SELECT
        COUNT(*) AS number_of_quarters,

        MAX(sales) FILTER (
            WHERE quarter = '2020-09-01'
        ) AS starting_sales,

        MAX(sales) FILTER (
            WHERE quarter = '2023-09-01'
        ) AS ending_sales,

        MAX(expenses) FILTER (
            WHERE quarter = '2020-09-01'
        ) AS starting_expenses,

        MAX(expenses) FILTER (
            WHERE quarter = '2023-09-01'
        ) AS ending_expenses,

        MAX(operating_profit) FILTER (
            WHERE quarter = '2020-09-01'
        ) AS starting_operating_profit,

        MAX(operating_profit) FILTER (
            WHERE quarter = '2023-09-01'
        ) AS ending_operating_profit,

        MAX(opm_percent) FILTER (
            WHERE quarter = '2020-09-01'
        ) AS starting_opm,

        MAX(opm_percent) FILTER (
            WHERE quarter = '2023-09-01'
        ) AS ending_opm,

        AVG(opm_percent) AS average_opm,

        AVG(expense_to_sales_percent)
            AS average_expense_to_sales_percent

    FROM company_performance
)

SELECT
    number_of_quarters,

    starting_sales,
    ending_sales,

    ROUND(
        ((ending_sales - starting_sales) * 100.0)
        / NULLIF(starting_sales, 0),
        2
    ) AS revenue_growth_percent,

    starting_expenses,
    ending_expenses,

    ROUND(
        ((ending_expenses - starting_expenses) * 100.0)
        / NULLIF(starting_expenses, 0),
        2
    ) AS expense_growth_percent,

    starting_operating_profit,
    ending_operating_profit,

    ROUND(
        ((ending_operating_profit - starting_operating_profit) * 100.0)
        / NULLIF(starting_operating_profit, 0),
        2
    ) AS operating_profit_growth_percent,

    starting_opm,
    ending_opm,

    ROUND(
        ending_opm - starting_opm,
        2
    ) AS opm_change_percentage_points,

    ROUND(
        average_opm,
        2
    ) AS average_opm,

    ROUND(
        average_expense_to_sales_percent,
        2
    ) AS average_expense_to_sales_percent

FROM summary;


/*
===============================================================================
END OF FILE 4
===============================================================================

EXPECTED BUSINESS OUTPUT:

This analysis should help establish:

1. How revenue, expenses and operating profit changed quarter by quarter.
2. When the operating margin deterioration became visible.
3. Whether expenses grew faster than revenue.
4. Whether the margin deterioration was sustained or temporary.
5. How operating profit translated into profit before tax and net profit.
6. Whether the company remained profitable despite lower operating margins.
7. Which unusual observations require further investigation.

PRELIMINARY OBSERVATIONS FROM THE ANALYSIS ALREADY PERFORMED:

- Revenue increased from 1,335 to 2,941 between September 2020
  and September 2023.
- Expenses increased from 1,075 to 2,634.
- Operating profit increased from 260 to 307.
- OPM declined from 20% to 10%.
- Expenses grew faster than revenue over the endpoint comparison.
- The sharpest deterioration became visible around September 2022.
- The company remained net profitable in all 13 quarters.
- September 2023 reported net profit exceeded PBT and requires investigation.

These are observations, not proof of specific operational cost drivers.

NEXT STEP:
Combine these findings with annual ratios, balance sheet, cash flow,
peer benchmarking and supplementary company disclosures before finalising
the root cause and management recommendations.

===============================================================================
*/
