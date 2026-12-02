
/*
PROJECT:
Financial Performance Diagnosis & Strategic Recommendations
Shyam Metalics & Energy Ltd.

FILE 03:
Peer Comparison Analysis

OBJECTIVE:
Compare the financial performance of nine steel companies
between September 2020 and September 2023.

BUSINESS QUESTIONS:
1. How much did revenue grow for each company?
2. How did operating profit margins change?
3. Which companies maintained stronger average margins?
4. How many loss-making quarters did companies report?
5. How does Shyam Metalics rank against its peers?
6. Is its margin decline comparable to the wider industry?

SQL CONCEPTS:
SELECT, JOIN, WHERE, GROUP BY, aggregate functions,
CASE WHEN, ROUND, CTE, window functions, FILTER,
NULLIF and ORDER BY.

TABLES USED:
fact_quarterly_pl
dim_company

COMPARISON PERIOD:
September 2020 to September 2023 (13 quarters)
*/


/* =========================================================
   SECTION 1: REVENUE GROWTH COMPARISON
   =========================================================

   BUSINESS QUESTIONS:
   1. What was each company's revenue in September 2020?
   2. What was its revenue in September 2023?
   3. What was the percentage revenue growth?
   4. Which companies recorded the highest growth?

   SQL CONCEPTS:
   JOIN, WHERE, GROUP BY, MAX, CASE WHEN,
   ROUND, NULLIF and conditional aggregation.
*/

WITH revenue_comparison AS
(
    SELECT
        c.company_name,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS revenue_sep_2020,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS revenue_sep_2023

    FROM fact_quarterly_pl f

    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE f.quarter IN (
        DATE '2020-09-01',
        DATE '2023-09-01'
    )

    GROUP BY c.company_name
)

SELECT
    company_name,
    revenue_sep_2020,
    revenue_sep_2023,

    ROUND(
        (
            (revenue_sep_2023 - revenue_sep_2020)
            / NULLIF(revenue_sep_2020, 0)
        ) * 100,
        2
    ) AS revenue_growth_percent,

    CASE
        WHEN revenue_sep_2023 > revenue_sep_2020
            THEN 'Revenue Increased'
        WHEN revenue_sep_2023 < revenue_sep_2020
            THEN 'Revenue Decreased'
        ELSE 'No Change'
    END AS revenue_trend

FROM revenue_comparison

ORDER BY revenue_growth_percent DESC;


/* =========================================================
   SECTION 2: OPERATING PROFIT MARGIN COMPARISON
   =========================================================

   BUSINESS QUESTIONS:
   1. What was the starting OPM?
   2. What was the ending OPM?
   3. How many percentage points did OPM change?
   4. Which companies improved or experienced deterioration?

   SQL CONCEPTS:
   JOIN, FILTER, GROUP BY, MAX, CASE WHEN and ROUND.

   IMPORTANT:
   OPM change is measured in percentage points,
   not percentage growth.
*/

WITH opm_comparison AS
(
    SELECT
        c.company_name,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS opm_sep_2020,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS opm_sep_2023

    FROM fact_quarterly_pl f

    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE f.quarter IN (
        DATE '2020-09-01',
        DATE '2023-09-01'
    )

    GROUP BY c.company_name
)

SELECT
    company_name,
    opm_sep_2020,
    opm_sep_2023,

    ROUND(
        (opm_sep_2023 - opm_sep_2020)::NUMERIC,
        2
    ) AS opm_change_percentage_points,

    CASE
        WHEN opm_sep_2023 > opm_sep_2020
            THEN 'Margin Improved'
        WHEN opm_sep_2023 < opm_sep_2020
            THEN 'Margin Declined'
        ELSE 'No Change'
    END AS margin_trend

FROM opm_comparison

ORDER BY opm_change_percentage_points DESC;


/* =========================================================
   SECTION 3: AVERAGE OPERATING PROFIT MARGIN
   =========================================================

   BUSINESS QUESTIONS:
   1. What was each company's average OPM?
   2. Which companies maintained stronger margins?
   3. How does Shyam Metalics compare with peers?

   SQL CONCEPTS:
   AVG, GROUP BY, JOIN, WHERE and ROUND.
*/

SELECT
    c.company_name,

    ROUND(
        AVG(f.opm_percent)::NUMERIC,
        2
    ) AS average_opm,

    COUNT(f.opm_percent) AS quarters_considered

FROM fact_quarterly_pl f

JOIN dim_company c
    ON f.company_id = c.company_id

WHERE f.quarter BETWEEN
    DATE '2020-09-01'
    AND DATE '2023-09-01'

GROUP BY c.company_name

ORDER BY average_opm DESC;


/* =========================================================
   SECTION 4: LOSS-MAKING QUARTERS
   =========================================================

   BUSINESS QUESTIONS:
   1. How many quarters did each company report
      negative net profit?
   2. Which companies experienced more loss-making
      quarters?
   3. Was Shyam Metalics profitable in all 13 quarters?

   SQL CONCEPTS:
   COUNT, CASE WHEN, SUM, GROUP BY and JOIN.
*/

SELECT
    c.company_name,

    COUNT(*) AS total_quarters,

    SUM(
        CASE
            WHEN f.net_profit < 0 THEN 1
            ELSE 0
        END
    ) AS loss_making_quarters,

    SUM(
        CASE
            WHEN f.net_profit >= 0 THEN 1
            ELSE 0
        END
    ) AS profitable_quarters

FROM fact_quarterly_pl f

JOIN dim_company c
    ON f.company_id = c.company_id

WHERE f.quarter BETWEEN
    DATE '2020-09-01'
    AND DATE '2023-09-01'

GROUP BY c.company_name

ORDER BY loss_making_quarters DESC;


/* =========================================================
   SECTION 5: PEER RANKING
   =========================================================

   BUSINESS QUESTIONS:
   1. Which company ranks highest in revenue growth?
   2. Which company has the strongest average OPM?
   3. Where does Shyam Metalics rank on both measures?

   SQL CONCEPTS:
   CTE, RANK(), DENSE_RANK(), AVG(), JOIN and ROUND().
*/

WITH peer_metrics AS
(
    SELECT
        c.company_name,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS revenue_sep_2020,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS revenue_sep_2023,

        AVG(f.opm_percent) AS average_opm

    FROM fact_quarterly_pl f

    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE f.quarter BETWEEN
        DATE '2020-09-01'
        AND DATE '2023-09-01'

    GROUP BY c.company_name
),

ranked_companies AS
(
    SELECT
        company_name,

        ROUND(
            (
                (revenue_sep_2023 - revenue_sep_2020)
                / NULLIF(revenue_sep_2020, 0)
            ) * 100,
            2
        ) AS revenue_growth_percent,

        ROUND(
            average_opm::NUMERIC,
            2
        ) AS average_opm

    FROM peer_metrics
)

SELECT
    company_name,
    revenue_growth_percent,
    average_opm,

    RANK() OVER (
        ORDER BY revenue_growth_percent DESC
    ) AS revenue_growth_rank,

    DENSE_RANK() OVER (
        ORDER BY average_opm DESC
    ) AS average_opm_rank

FROM ranked_companies

ORDER BY revenue_growth_rank;


/* =========================================================
   SECTION 6: CONSOLIDATED PEER COMPARISON
   =========================================================

   BUSINESS QUESTIONS:
   1. How did all nine companies perform across
      revenue growth and operating margins?
   2. Which companies grew revenue while improving OPM?
   3. Which companies experienced margin deterioration?
   4. How does Shyam Metalics compare overall?

   PURPOSE:
   This is the consolidated output for peer analysis.
   It brings the main performance indicators together
   into one result for interpretation and reporting.

   SQL CONCEPTS:
   Multiple CTEs, JOIN, FILTER, AVG, COUNT,
   CASE WHEN, ROUND, NULLIF and window functions.
*/

WITH peer_analysis AS
(
    SELECT
        c.company_name,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS revenue_sep_2020,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS revenue_sep_2023,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS opm_sep_2020,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS opm_sep_2023,

        AVG(f.opm_percent) AS average_opm,

        COUNT(*) FILTER (
            WHERE f.net_profit < 0
        ) AS loss_making_quarters

    FROM fact_quarterly_pl f

    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE f.quarter BETWEEN
        DATE '2020-09-01'
        AND DATE '2023-09-01'

    GROUP BY c.company_name
),

final_peer_comparison AS
(
    SELECT
        company_name,
        revenue_sep_2020,
        revenue_sep_2023,

        ROUND(
            (
                (revenue_sep_2023 - revenue_sep_2020)
                / NULLIF(revenue_sep_2020, 0)
            ) * 100,
            2
        ) AS revenue_growth_percent,

        opm_sep_2020,
        opm_sep_2023,

        ROUND(
            (opm_sep_2023 - opm_sep_2020)::NUMERIC,
            2
        ) AS opm_change_percentage_points,

        ROUND(
            average_opm::NUMERIC,
            2
        ) AS average_opm,

        loss_making_quarters,

        CASE
            WHEN opm_sep_2023 > opm_sep_2020
                THEN 'Margin Improved'
            WHEN opm_sep_2023 < opm_sep_2020
                THEN 'Margin Declined'
            ELSE 'No Change'
        END AS margin_trend

    FROM peer_analysis
)

SELECT
    *,

    RANK() OVER (
        ORDER BY revenue_growth_percent DESC
    ) AS revenue_growth_rank,

    DENSE_RANK() OVER (
        ORDER BY average_opm DESC
    ) AS average_opm_rank

FROM final_peer_comparison

ORDER BY revenue_growth_rank;



/* =========================================================
   SECTION 7: REVENUE GROWTH VS MARGIN MOVEMENT
   =========================================================

   BUSINESS QUESTION:
   Are companies converting revenue growth into
   improved operating margins?

   SQL CONCEPTS:
   CTE, CASE WHEN, JOIN, FILTER and ROUND.
*/

WITH company_performance AS
(
    SELECT
        c.company_name,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS revenue_start,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS revenue_end,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS opm_start,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS opm_end

    FROM fact_quarterly_pl f

    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE f.quarter BETWEEN
        DATE '2020-09-01'
        AND DATE '2023-09-01'

    GROUP BY c.company_name
)

SELECT
    company_name,

    ROUND(
        ((revenue_end - revenue_start)
        / NULLIF(revenue_start, 0) * 100)::NUMERIC,
        2
    ) AS revenue_growth_percent,

    ROUND(
        (opm_end - opm_start)::NUMERIC,
        2
    ) AS opm_change_percentage_points,

    CASE
        WHEN revenue_end > revenue_start
             AND opm_end > opm_start
            THEN 'Revenue Growth + Margin Improvement'

        WHEN revenue_end > revenue_start
             AND opm_end < opm_start
            THEN 'Revenue Growth + Margin Decline'

        WHEN revenue_end < revenue_start
             AND opm_end > opm_start
            THEN 'Revenue Decline + Margin Improvement'

        WHEN revenue_end < revenue_start
             AND opm_end < opm_start
            THEN 'Revenue Decline + Margin Decline'

        ELSE 'Mixed / No Change'
    END AS performance_category

FROM company_performance

ORDER BY revenue_growth_percent DESC;


/* =========================================================
   SECTION 8: SHYAM METALICS VS PEER-GROUP AVERAGE
   =========================================================

   BUSINESS QUESTIONS:
   1. What is Shyam Metalics' OPM change?
   2. What is the average OPM change of the other
      eight companies?
   3. How much worse or better is Shyam's performance?

   SQL CONCEPTS:
   CTE, FILTER, AVG, JOIN, WHERE, ROUND and subqueries.
*/

WITH company_opm AS
(
    SELECT
        c.company_name,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS opm_start,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS opm_end

    FROM fact_quarterly_pl f

    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE f.quarter IN (
        DATE '2020-09-01',
        DATE '2023-09-01'
    )

    GROUP BY c.company_name
),

opm_changes AS
(
    SELECT
        company_name,
        opm_start,
        opm_end,

        (opm_end - opm_start) AS opm_change

    FROM company_opm
),

peer_average AS
(
    SELECT
        AVG(opm_change) AS average_peer_opm_change

    FROM opm_changes

    WHERE company_name <> 'Shyam Metalics & Energy Ltd'
)

SELECT
    s.company_name,

    s.opm_start,
    s.opm_end,

    ROUND(
        s.opm_change::NUMERIC,
        2
    ) AS shyam_opm_change_pp,

    ROUND(
        p.average_peer_opm_change::NUMERIC,
        2
    ) AS average_peer_opm_change_pp,

    ROUND(
        (s.opm_change - p.average_peer_opm_change)::NUMERIC,
        2
    ) AS difference_vs_peer_average_pp,

    CASE
        WHEN s.opm_change < p.average_peer_opm_change
            THEN 'Worse than Peer Average'
        WHEN s.opm_change > p.average_peer_opm_change
            THEN 'Better than Peer Average'
        ELSE 'Equal to Peer Average'
    END AS relative_performance

FROM opm_changes s

CROSS JOIN peer_average p

WHERE s.company_name = 'Shyam Metalics & Energy Ltd';




/* =========================================================
   SECTION 9: FINAL TARGET COMPANY POSITIONING
   =========================================================

   BUSINESS PURPOSE:
   Summarise Shyam Metalics' relative performance
   against the eight peer companies.

   SQL CONCEPTS:
   CTE, JOIN, FILTER, AVG, COUNT, NULLIF,
   ROUND, RANK, window functions and CROSS JOIN.
*/

WITH company_metrics AS
(
    SELECT
        c.company_name,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS revenue_start,

        MAX(f.sales) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS revenue_end,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2020-09-01'
        ) AS opm_start,

        MAX(f.opm_percent) FILTER (
            WHERE f.quarter = DATE '2023-09-01'
        ) AS opm_end,

        AVG(f.opm_percent) AS average_opm,

        COUNT(*) FILTER (
            WHERE f.net_profit < 0
        ) AS loss_making_quarters

    FROM fact_quarterly_pl f

    JOIN dim_company c
        ON f.company_id = c.company_id

    WHERE f.quarter BETWEEN
        DATE '2020-09-01'
        AND DATE '2023-09-01'

    GROUP BY c.company_name
),

calculated_metrics AS
(
    SELECT
        company_name,

        ROUND(
            (
                (revenue_end - revenue_start)
                / NULLIF(revenue_start, 0) * 100
            )::NUMERIC,
            2
        ) AS revenue_growth_percent,

        opm_start,
        opm_end,

        ROUND(
            (opm_end - opm_start)::NUMERIC,
            2
        ) AS opm_change_pp,

        ROUND(
            average_opm::NUMERIC,
            2
        ) AS average_opm,

        loss_making_quarters

    FROM company_metrics
),

ranked_metrics AS
(
    SELECT
        *,

        RANK() OVER (
            ORDER BY revenue_growth_percent DESC
        ) AS revenue_growth_rank,

        DENSE_RANK() OVER (
            ORDER BY average_opm DESC
        ) AS average_opm_rank

    FROM calculated_metrics
),

peer_average AS
(
    SELECT
        AVG(opm_change_pp) AS peer_average_opm_change

    FROM ranked_metrics

    WHERE company_name <> 'Shyam Metalics & Energy Ltd'
)

SELECT
    s.company_name,

    s.revenue_growth_percent,
    s.revenue_growth_rank,

    s.opm_start,
    s.opm_end,
    s.opm_change_pp,

    s.average_opm,
    s.average_opm_rank,

    s.loss_making_quarters,

    ROUND(
        p.peer_average_opm_change::NUMERIC,
        2
    ) AS peer_average_opm_change_pp,

    ROUND(
        (s.opm_change_pp - p.peer_average_opm_change)::NUMERIC,
        2
    ) AS difference_vs_peer_average_pp,

    CASE
        WHEN s.opm_change_pp < p.peer_average_opm_change
            THEN 'Below Peer Performance'
        WHEN s.opm_change_pp > p.peer_average_opm_change
            THEN 'Above Peer Performance'
        ELSE 'At Peer Average'
    END AS overall_margin_position

FROM ranked_metrics s

CROSS JOIN peer_average p

WHERE s.company_name = 'Shyam Metalics & Energy Ltd';


/*
=========================================================
EXECUTION FINDINGS – FILE 03
PEER COMPARISON ANALYSIS
=========================================================

COMPARISON PERIOD:
September 2020 to September 2023 (13 quarters)

1. REVENUE GROWTH:
   - All nine companies recorded revenue growth.
   - Gallantt Ispat recorded the highest growth at 335.78%.
   - Shyam Metalics recorded 120.30% growth,
     ranking third among nine companies.

2. OPERATING PROFIT MARGIN:
   - Three companies improved their OPM.
   - One company maintained its OPM.
   - Five companies experienced OPM deterioration.
   - Shyam Metalics' OPM declined from 20% to 10%,
     a decline of 10 percentage points.
   - This was the largest decline, tied with
     Jindal Steel & Power.

3. AVERAGE OPM:
   - Shyam Metalics recorded an average OPM of 18.23%.
   - It ranked sixth among nine companies.

4. LOSS-MAKING QUARTERS:
   - Shyam Metalics reported zero loss-making quarters.
   - It remained net profitable across all 13 quarters.

5. REVENUE GROWTH VS MARGIN MOVEMENT:
   - Three companies recorded revenue growth
     alongside margin improvement.
   - Five companies recorded revenue growth
     alongside margin deterioration.
   - One company recorded no OPM change.

6. PEER-GROUP COMPARISON:
   - Shyam Metalics' OPM change: -10.00 percentage points.
   - Average OPM change of the other eight companies:
     -2.88 percentage points.
   - Difference: -7.13 percentage points.
   - Shyam Metalics performed below the peer average
     in terms of OPM movement.

7. FINAL COMPANY POSITIONING:
   - Revenue growth rank: 3
   - Average OPM rank: 6
   - OPM deterioration: 10 percentage points
   - Loss-making quarters: 0

CONCLUSION:

Shyam Metalics achieved strong revenue growth during
the comparison period but experienced substantial
operating margin deterioration.

Its margin decline was considerably greater than the
average movement among its eight peers.

The peer comparison establishes the financial
performance gap and supports further investigation
of the company's quarterly operating performance.

The analysis identifies a financial trend and does
not independently establish its operational cause.

=========================================================
END OF FILE 03
=========================================================
*/
