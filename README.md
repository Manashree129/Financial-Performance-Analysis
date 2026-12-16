# Business Performance Diagnosis | Python, SQL & Power BI

## Project Overview

This project analyses the financial performance of nine Indian steel companies to understand profitability trends, evaluate operational efficiency, and compare financial performance across industry peers.

The primary objective is to investigate why operating profit margins may decline despite revenue growth and identify the financial and operational factors contributing to this trend.

The analysis uses Python for data understanding and exploratory data analysis, PostgreSQL for SQL-based analysis, and Power BI for interactive dashboards and business insights.

## Business Problem

Revenue growth does not always translate into improved profitability. Companies may experience declining operating profit margins when operating expenses increase faster than revenue.

This project focuses on answering the following business questions:

- How has revenue and operating profitability changed over time?
- Why are operating profit margins declining despite revenue growth?
- How do the selected companies compare in terms of profitability?
- Which companies demonstrate better operational and financial efficiency?
- What do financial position and capital efficiency indicators reveal about company performance?

## Companies Analysed

The analysis covers nine Indian steel companies:

1. Shyam Metalics & Energy
2. Gallantt Ispat
3. Godawari Power & Ispat
4. Jindal Steel & Power
5. JSW Steel
6. Sarda Energy & Minerals
7. Steel Authority of India Limited (SAIL)
8. Tata Metaliks
9. Tata Steel

## Dataset

**Source:** [Detailed Financial Data of 4,456 NSE and BSE Companies – Kaggle](https://www.kaggle.com/datasets/sameerprogrammer/detailed-financial-data-of-4456-nse-and-bse-company)

The original dataset contains financial information for NSE and BSE-listed companies. A subset of nine steel companies was selected for this analysis.

The project uses the following financial datasets:

- Quarterly Profit & Loss Statements
- Annual Profit & Loss Statements
- Balance Sheet Data
- Cash Flow Statements
- Financial Ratios

## Tools & Technologies

| Tool | Purpose |
|---|---|
| Python | Data understanding and exploratory data analysis |
| Pandas | Data manipulation and analysis |
| PostgreSQL | SQL-based financial analysis |
| Power BI | Interactive dashboards and visualisation |
| DAX | KPI calculations and financial measures |

## Project Workflow

### 1. Data Understanding
- Explored the original financial dataset.
- Examined the available financial statements and data structure.
- Selected nine steel companies for comparative analysis.
- Identified relevant financial metrics.

### 2. Data Preparation
- Prepared financial datasets for analysis.
- Inspected data quality and consistency.
- Organised datasets for further analysis.

### 3. SQL Analysis
- Loaded the prepared financial data into PostgreSQL.
- Organised the data into structured tables.
- Performed financial analysis using SQL queries.
- Compared profitability and financial performance across companies.

### 4. Power BI Dashboard Development

Developed dashboards covering three major analytical areas:

**Page 1 – Profitability & Operating Performance**
- Revenue trends
- Operating profit performance
- Operating profit margin
- Expense and profitability trends

**Page 2 – Peer Benchmarking**
- Company-wise profitability comparison
- Operating margin comparison
- Financial performance across selected companies
- Differences in peer performance

**Page 3 – Financial Position & Capital Efficiency**
- Financial position analysis
- Balance sheet indicators
- Capital efficiency metrics
- Comparison of financial strength across companies

### 5. Business Insights

Interpreted the analytical results to identify profitability trends, understand operating cost pressures and evaluate differences in financial performance among the selected companies.

## Key Areas of Analysis

- Revenue growth and profitability trends
- Operating expense growth and margin pressure
- Operating profit margin comparison
- Peer-level financial benchmarking
- Financial position and capital efficiency

## Database Structure

The PostgreSQL data model includes the following tables:

- `dim_company`
- `fact_quarterly_pl`
- `fact_annual_pl`
- `fact_balance_sheet`
- `fact_cash_flow`
- `fact_ratios`

## Project Objective

This project demonstrates an end-to-end financial data analysis workflow, combining Python, PostgreSQL and Power BI to transform structured financial data into meaningful business insights.

It highlights how financial analysis and peer benchmarking can help evaluate company performance, identify profitability challenges and support data-driven business decisions.
