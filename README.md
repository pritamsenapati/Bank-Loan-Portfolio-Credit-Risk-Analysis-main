# Bank Loan Portfolio & Credit Risk Analysis

An end-to-end **Data Analyst portfolio project** using SQL and Power BI to analyze portfolio size, funding trends, default risk, concentration, and realized return across **38,576 consumer-loan records**.

## Business question

Where are credit risk and weak realized returns concentrated in the loan portfolio, and which segments should receive closer monitoring?

## Headline results

| Metric | Result |
|---|---:|
| Loans | **38,576** |
| Total funded | **$435.76M** |
| Resolved loans | **37,478** |
| Default rate among resolved loans | **14.23%** |
| Resolved accounting ROI | **7.67%** |
| Small Business funded volume | **$22.78M** |
| Small Business accounting ROI | **-2.82%** |
| 36-month default rate | **10.71%** |
| 60-month default rate | **25.00%** |

## 1. Power BI Dashboard

The primary reporting deliverable is a **4-page interactive Power BI dashboard** covering portfolio health, exposure, credit risk, and loan performance.

### Overview

![Bank Loan Analytics Overview](06_images/overview_dashboard.png)

### Portfolio Analysis

![Portfolio Analysis Dashboard](06_images/portfolio_analysis_dashboard.png)

### Risk Analysis

![Risk Analysis Dashboard](06_images/risk_analysis_dashboard.png)

### Loan Performance Analysis

![Loan Performance Analysis Dashboard](06_images/loan_performance_dashboard.png)

**Dashboard files**
- `03_powerbi/Bank_Loan_Analysis_Dashboard.pbix`
- `03_powerbi/DAX_Measures.dax`

## 2. SQL Analysis

The SQL layer contains the detailed portfolio analysis used to support the dashboard and business findings.

**Main files**
- `02_sql/Bank_Loan_SQL_Analysis.sql`
- `07_reports/Bank_Loan_SQL_Queries_and_Results.pdf`
- `05_outputs/` — exported KPI and segment-level result tables

The analysis includes:
- data-quality, null, duplicate, range, and status checks
- executive portfolio KPIs
- monthly applications and funding trends
- MoM change, rolling 3-month averages, and cumulative exposure
- origination-cohort analysis
- `CTE`, `LAG`, `ROW_NUMBER`, `RANK`, `DENSE_RANK`, and `NTILE`
- risk segmentation by grade, purpose, term, DTI, income, state, home ownership, verification status, and employment length
- state concentration analysis
- accounting ROI by portfolio, grade, and purpose
- grade x term, grade x DTI, and purpose x term risk-return analysis
- loan-size deciles and scenario-based LGD analysis

## 3. Bonus / Stretch Analysis — Python & Predictive Modeling

The notebook is an additional analytical extension rather than the main project deliverable. It keeps the same business problem and uses a chronological Train → Validation → Final Test workflow for risk-ranking experiments.

- `04_notebooks/Credit_Risk_Analytics_and_Loan_Default_Prediction.ipynb`
- `07_reports/Bank_Loan_Python_Analysis_Results_Report.pdf`
- `07_reports/Bank_Loan_Business_Analysis_Report.pdf`

For a Data Analyst portfolio review, start with the **Power BI dashboard and SQL findings**. The notebook can be discussed as an optional extension if predictive modeling comes up in an interview.

## Key business findings

- The portfolio contains **38,576 loans totaling $435.8M**.
- The default rate is **14.23% among 37,478 resolved loans**.
- Default risk rises from approximately **5.7% for Grade A** to **33.1% for Grade G**.
- **60-month loans default at ~25.0%**, compared with **~10.7% for 36-month loans**.
- **Small Business loans are the only purpose segment with negative accounting ROI (-2.82%)**, representing approximately **$22.8M in funded volume**.
- California is the largest state exposure at approximately **18% of funded amount**.

## Business recommendation

Prioritize closer review of the **Small Business** portfolio and monitor its grade and term composition. The segment combines negative realized accounting ROI with meaningful funded exposure, making it the clearest area for deeper underwriting and portfolio-monitoring review.

## Project structure

```text
Bank Loan Portfolio & Credit Risk Analysis/
│
├── README.md
├── requirements.txt
├── .gitignore
│
├── 01_data/
│   └── Financial_loan_data.csv
│
├── 02_sql/
│   └── Bank_Loan_SQL_Analysis.sql
│
├── 03_powerbi/
│   ├── Bank_Loan_Analysis_Dashboard.pbix
│   └── DAX_Measures
│
├── 04_notebooks/
│   └── Credit_Risk_Analytics_and_Loan_Default_Prediction.ipynb
│
├── 05_outputs/
│   ├── executive_kpis.csv
│   ├── grade_risk.csv
│   ├── grade_term_risk_return.csv
│   ├── term_risk.csv
│   ├── dti_band_risk.csv
│   ├── purpose_profitability.csv
│   ├── state_exposure.csv
│   ├── monthly_portfolio_trend.csv
│   ├── model_metrics.csv
│   └── threshold_sensitivity.csv
│
├── 06_images/
│   ├── overview_dashboard.png
│   ├── portfolio_analysis_dashboard.png
│   ├── risk_analysis_dashboard.png
│   └── loan_performance_dashboard.png
│
├── 07_reports/
│   ├── Bank_Loan_SQL_Queries_and_Results.pdf
│   ├── Bank_Loan_Python_Analysis_Results_Report.pdf
│   └── Bank_Loan_Business_Analysis_Report.pdf
│
└── 08_docs/
    └── Data_Dictionary_and_Rules.md
```

## Data source

Curated Lending Club-derived public loan dataset. The project uses the available `ISSUE_DATE` field for monthly, cohort, and chronological analysis.

## How to run

For SQL, load `01_data/Financial_loan_data.csv` into a MySQL table named `financial_loan_data`, then run:

```text
02_sql/Bank_Loan_SQL_Analysis.sql
```

For Power BI, open:

```text
03_powerbi/Bank_Loan_Analysis_Dashboard.pbix
```

For the optional notebook extension:

```bash
python -m venv .venv
pip install -r requirements.txt
jupyter notebook 04_notebooks/Credit_Risk_Analytics_and_Loan_Default_Prediction.ipynb
```

## Notes

- Accounting ROI is retrospective and simplified; it is not IRR.
- Current loans are excluded from the resolved-loan default-rate denominator because their final outcomes are unknown.
- The predictive-modeling notebook is a portfolio-learning extension, not a production underwriting system.
