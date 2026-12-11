-- ============================================================================
--                  BANK LOAN PORTFOLIO & CREDIT RISK ANALYSIS
-- ============================================================================
-- Dataset : financial_loan_data (38,576 rows, 23 columns)

-- SECTION 0: DATA QUALITY & RECONCILIATION
-- ============================================================================

-- 0.1 Row count, unique IDs, and duplicate-ID check
SELECT
    COUNT(*) AS Row_Count,
    COUNT(DISTINCT ID) AS Unique_Loan_IDs,
    COUNT(*) - COUNT(DISTINCT ID) AS Duplicate_ID_Rows
FROM financial_loan_data;


-- 0.2 Null / blank checks on important analytical fields
SELECT
    SUM(CASE WHEN LOAN_AMOUNT IS NULL THEN 1 ELSE 0 END) AS Loan_Amount_Nulls,
    SUM(CASE WHEN LOAN_STATUS IS NULL OR TRIM(LOAN_STATUS) = '' THEN 1 ELSE 0 END) AS Loan_Status_Nulls,
    SUM(CASE WHEN ISSUE_DATE IS NULL THEN 1 ELSE 0 END) AS Issue_Date_Nulls,
    SUM(CASE WHEN ANNUAL_INCOME IS NULL THEN 1 ELSE 0 END) AS Income_Nulls,
    SUM(CASE WHEN DTI IS NULL THEN 1 ELSE 0 END) AS DTI_Nulls,
    SUM(CASE WHEN INT_RATE IS NULL THEN 1 ELSE 0 END) AS Interest_Rate_Nulls,
    SUM(CASE WHEN EMP_TITLE IS NULL OR TRIM(EMP_TITLE) = '' THEN 1 ELSE 0 END) AS Missing_Employment_Title
FROM financial_loan_data;


-- 0.3 Numeric range / sanity checks
SELECT
    MIN(LOAN_AMOUNT) AS Min_Loan_Amount,
    MAX(LOAN_AMOUNT) AS Max_Loan_Amount,
    ROUND(AVG(LOAN_AMOUNT), 2) AS Avg_Loan_Amount,
    ROUND(MIN(INT_RATE) * 100, 2) AS Min_Interest_Rate_Pct,
    ROUND(MAX(INT_RATE) * 100, 2) AS Max_Interest_Rate_Pct,
    ROUND(MIN(DTI) * 100, 2) AS Min_DTI_Pct,
    ROUND(MAX(DTI) * 100, 2) AS Max_DTI_Pct
FROM financial_loan_data;


-- 0.4 Loan-status values and counts
SELECT
    LOAN_STATUS,
    COUNT(*) AS Loans
FROM financial_loan_data
GROUP BY LOAN_STATUS
ORDER BY Loans DESC;


-- ============================================================================
-- SECTION 1: EXECUTIVE PORTFOLIO KPIs
-- ============================================================================

-- 1.1 Main portfolio KPIs -- ALL loans including Current
SELECT
    COUNT(*) AS Total_Loans,
    SUM(LOAN_AMOUNT) AS Total_Funded_Amount,
    SUM(TOTAL_PAYMENT) AS Total_Amount_Received,
    ROUND(AVG(LOAN_AMOUNT), 2) AS Avg_Loan_Amount,
    ROUND(AVG(INSTALLMENT), 2) AS Avg_Installment,
    ROUND(AVG(INT_RATE) * 100, 2) AS Avg_Interest_Rate_Pct,
    ROUND(AVG(DTI) * 100, 2) AS Avg_DTI_Pct
FROM financial_loan_data;


-- 1.2 Resolved-loan credit-risk and realized-return KPIs
WITH resolved AS (
    SELECT *
    FROM financial_loan_data
    WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
)
SELECT
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Resolved_Funded_Amount,
    SUM(TOTAL_PAYMENT) AS Resolved_Amount_Received,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM resolved;


-- 1.3 Good loan vs bad loan vs open loan summary
SELECT
    CASE
        WHEN LOAN_STATUS = 'Fully Paid' THEN 'Good Loan'
        WHEN LOAN_STATUS = 'Charged Off' THEN 'Bad Loan'
        ELSE 'Open Loan'
    END AS Loan_Category,
    COUNT(*) AS Loan_Count,
    SUM(LOAN_AMOUNT) AS Total_Funded,
    SUM(TOTAL_PAYMENT) AS Total_Received,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS Pct_of_All_Loans
FROM financial_loan_data
GROUP BY Loan_Category
ORDER BY Loan_Count DESC;


-- 1.4 Loan-status portfolio share -- this is NOT the resolved default rate
SELECT
    LOAN_STATUS,
    COUNT(*) AS Loans,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS Pct_of_All_Loans,
    SUM(LOAN_AMOUNT) AS Funded_Amount,
    SUM(TOTAL_PAYMENT) AS Amount_Received
FROM financial_loan_data
GROUP BY LOAN_STATUS
ORDER BY Loans DESC;


-- ============================================================================
-- SECTION 2: MONTHLY PORTFOLIO TREND ANALYSIS
-- ============================================================================

-- 2.1 Monthly applications, funded amount, amount received,
--     month-over-month movement, and rolling 3-month funding average
WITH monthly AS (
    SELECT
        DATE_FORMAT(ISSUE_DATE, '%Y-%m-01') AS Month_Start,
        COUNT(*) AS Total_Applications,
        SUM(LOAN_AMOUNT) AS Total_Funded,
        SUM(TOTAL_PAYMENT) AS Total_Received
    FROM financial_loan_data
    GROUP BY DATE_FORMAT(ISSUE_DATE, '%Y-%m-01')
), trend AS (
    SELECT
        *,
        LAG(Total_Applications) OVER (ORDER BY Month_Start) AS Previous_Month_Applications,
        LAG(Total_Funded) OVER (ORDER BY Month_Start) AS Previous_Month_Funded,
        AVG(Total_Funded) OVER (
            ORDER BY Month_Start
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ) AS Rolling_3M_Avg_Funded
    FROM monthly
)
SELECT
    DATE_FORMAT(Month_Start, '%Y-%m') AS Month_Year,
    Total_Applications,
    Total_Funded,
    Total_Received,
    Total_Applications - Previous_Month_Applications AS MoM_Application_Change,
    ROUND(
        100.0 * (Total_Applications - Previous_Month_Applications)
        / NULLIF(Previous_Month_Applications, 0), 2
    ) AS MoM_Applications_Pct,
    Total_Funded - Previous_Month_Funded AS MoM_Funding_Change,
    ROUND(
        100.0 * (Total_Funded - Previous_Month_Funded)
        / NULLIF(Previous_Month_Funded, 0), 2
    ) AS MoM_Funding_Pct,
    ROUND(Rolling_3M_Avg_Funded, 0) AS Rolling_3M_Avg_Funded
FROM trend
ORDER BY Month_Start;


-- 2.2 Monthly portfolio share and cumulative funded exposure
WITH monthly AS (
    SELECT
        DATE_FORMAT(ISSUE_DATE, '%Y-%m-01') AS Month_Start,
        COUNT(*) AS Applications,
        SUM(LOAN_AMOUNT) AS Funded_Amount
    FROM financial_loan_data
    GROUP BY DATE_FORMAT(ISSUE_DATE, '%Y-%m-01')
)
SELECT
    DATE_FORMAT(Month_Start, '%Y-%m') AS Month_Year,
    Applications,
    Funded_Amount,
    ROUND(100.0 * Funded_Amount / SUM(Funded_Amount) OVER (), 2) AS Portfolio_Funding_Share_Pct,
    SUM(Funded_Amount) OVER (
        ORDER BY Month_Start ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS Cumulative_Funded_Amount
FROM monthly
ORDER BY Month_Start;


-- ============================================================================
-- SECTION 3: ORIGINATION-COHORT ANALYSIS
-- ============================================================================

-- 3.1 Default rate by issue-month cohort
-- Descriptive origination cohort analysis; not a full months-on-book vintage curve.
SELECT
    DATE_FORMAT(ISSUE_DATE, '%Y-%m') AS Origination_Cohort,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY DATE_FORMAT(ISSUE_DATE, '%Y-%m')
ORDER BY Origination_Cohort;


-- 3.2 Rank origination cohorts by default rate
WITH cohort_risk AS (
    SELECT
        DATE_FORMAT(ISSUE_DATE, '%Y-%m') AS Origination_Cohort,
        COUNT(*) AS Resolved_Loans,
        ROUND(
            100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
            / COUNT(*), 2
        ) AS Default_Rate_Pct
    FROM financial_loan_data
    WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
    GROUP BY DATE_FORMAT(ISSUE_DATE, '%Y-%m')
)
SELECT
    *,
    DENSE_RANK() OVER (ORDER BY Default_Rate_Pct DESC) AS Risk_Rank
FROM cohort_risk
ORDER BY Risk_Rank, Origination_Cohort;


-- ============================================================================
-- SECTION 4: PORTFOLIO DISTRIBUTION & CONCENTRATION
-- ============================================================================

-- 4.1 Loan-purpose distribution
SELECT
    PURPOSE AS Loan_Purpose,
    COUNT(*) AS Total_Loans,
    SUM(LOAN_AMOUNT) AS Total_Funded,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS Loan_Share_Pct,
    ROUND(100.0 * SUM(LOAN_AMOUNT) / SUM(SUM(LOAN_AMOUNT)) OVER (), 2) AS Funding_Share_Pct
FROM financial_loan_data
GROUP BY PURPOSE
ORDER BY Total_Funded DESC;


-- 4.2 Loan-grade distribution
SELECT
    GRADE,
    COUNT(*) AS Total_Loans,
    SUM(LOAN_AMOUNT) AS Total_Funded,
    ROUND(AVG(INT_RATE) * 100, 2) AS Avg_Interest_Rate_Pct,
    ROUND(AVG(DTI) * 100, 2) AS Avg_DTI_Pct,
    ROUND(100.0 * SUM(LOAN_AMOUNT) / SUM(SUM(LOAN_AMOUNT)) OVER (), 2) AS Funding_Share_Pct
FROM financial_loan_data
GROUP BY GRADE
ORDER BY GRADE;


-- 4.3 State-level exposure with ROW_NUMBER / RANK / DENSE_RANK
WITH state_exposure AS (
    SELECT
        ADDRESS_STATE AS State,
        COUNT(*) AS Total_Loans,
        SUM(LOAN_AMOUNT) AS Total_Funded
    FROM financial_loan_data
    GROUP BY ADDRESS_STATE
)
SELECT
    State,
    Total_Loans,
    Total_Funded,
    ROUND(100.0 * Total_Funded / SUM(Total_Funded) OVER (), 2) AS Portfolio_Share_Pct,
    ROW_NUMBER() OVER (ORDER BY Total_Funded DESC) AS Row_Num,
    RANK() OVER (ORDER BY Total_Funded DESC) AS Rank_With_Gaps,
    DENSE_RANK() OVER (ORDER BY Total_Funded DESC) AS Dense_Rank_No_Gaps
FROM state_exposure
ORDER BY Total_Funded DESC;


-- 4.4 Top-10 states and cumulative portfolio exposure
WITH state_exposure AS (
    SELECT
        ADDRESS_STATE AS State,
        SUM(LOAN_AMOUNT) AS Funded_Amount
    FROM financial_loan_data
    GROUP BY ADDRESS_STATE
), ranked AS (
    SELECT
        State,
        Funded_Amount,
        DENSE_RANK() OVER (ORDER BY Funded_Amount DESC) AS Exposure_Rank,
        SUM(Funded_Amount) OVER (
            ORDER BY Funded_Amount DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS Cumulative_Funded
    FROM state_exposure
)
SELECT
    State,
    Funded_Amount,
    Exposure_Rank,
    ROUND(100.0 * Funded_Amount / SUM(Funded_Amount) OVER (), 2) AS State_Share_Pct,
    ROUND(100.0 * Cumulative_Funded / SUM(Funded_Amount) OVER (), 2) AS Cumulative_Share_Pct
FROM ranked
WHERE Exposure_Rank <= 10
ORDER BY Exposure_Rank;


-- ============================================================================
-- SECTION 5: CREDIT RISK SEGMENTATION
-- Population for default-rate queries = resolved loans only.
-- ============================================================================

-- 5.1 Default rate by grade
SELECT
    GRADE,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY GRADE
ORDER BY GRADE;


-- 5.2 Default rate by loan purpose
SELECT
    PURPOSE,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY PURPOSE
ORDER BY Default_Rate_Pct DESC, Resolved_Loans DESC;


-- 5.3 Default rate by loan term
SELECT
    TRIM(TERM) AS Loan_Term,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY TRIM(TERM)
ORDER BY Default_Rate_Pct DESC;


-- 5.4 DTI-band risk analysis
-- Dataset DTI maximum is below 30%, so bands use ranges that actually exist.
WITH dti_banded AS (
    SELECT
        CASE
            WHEN DTI < 0.10 THEN '<10%'
            WHEN DTI < 0.20 THEN '10-20%'
            ELSE '20-30%'
        END AS DTI_Band,
        CASE
            WHEN DTI < 0.10 THEN 1
            WHEN DTI < 0.20 THEN 2
            ELSE 3
        END AS DTI_Sort,
        LOAN_STATUS,
        LOAN_AMOUNT
    FROM financial_loan_data
    WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
)
SELECT
    DTI_Band,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM dti_banded
GROUP BY DTI_Band, DTI_Sort
ORDER BY DTI_Sort;


-- 5.5 Income-bracket risk analysis
WITH income_banded AS (
    SELECT
        CASE
            WHEN ANNUAL_INCOME < 30000 THEN '1. <$30K'
            WHEN ANNUAL_INCOME < 50000 THEN '2. $30-50K'
            WHEN ANNUAL_INCOME < 75000 THEN '3. $50-75K'
            WHEN ANNUAL_INCOME < 100000 THEN '4. $75-100K'
            WHEN ANNUAL_INCOME < 150000 THEN '5. $100-150K'
            ELSE '6. $150K+'
        END AS Income_Bracket,
        LOAN_STATUS,
        LOAN_AMOUNT
    FROM financial_loan_data
    WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
)
SELECT
    Income_Bracket,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM income_banded
GROUP BY Income_Bracket
ORDER BY Income_Bracket;


-- 5.6 State-level default rate with minimum sample size
SELECT
    ADDRESS_STATE AS State,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY ADDRESS_STATE
HAVING COUNT(*) >= 200
ORDER BY Default_Rate_Pct DESC, Resolved_Loans DESC
LIMIT 15;


-- ============================================================================
-- SECTION 6: BORROWER PROFILE ANALYSIS
-- ============================================================================

-- 6.1 Default rate by home ownership
SELECT
    HOME_OWNERSHIP,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY HOME_OWNERSHIP
ORDER BY Default_Rate_Pct DESC;


-- 6.2 Default rate by verification status
SELECT
    VERIFICATION_STATUS,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY VERIFICATION_STATUS
ORDER BY Default_Rate_Pct DESC;


-- 6.3 Default rate by employment length
SELECT
    EMP_LENGTH,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY EMP_LENGTH
ORDER BY
    CASE
        WHEN EMP_LENGTH = '< 1 year' THEN 0
        WHEN EMP_LENGTH = '1 year' THEN 1
        WHEN EMP_LENGTH = '2 years' THEN 2
        WHEN EMP_LENGTH = '3 years' THEN 3
        WHEN EMP_LENGTH = '4 years' THEN 4
        WHEN EMP_LENGTH = '5 years' THEN 5
        WHEN EMP_LENGTH = '6 years' THEN 6
        WHEN EMP_LENGTH = '7 years' THEN 7
        WHEN EMP_LENGTH = '8 years' THEN 8
        WHEN EMP_LENGTH = '9 years' THEN 9
        WHEN EMP_LENGTH = '10+ years' THEN 10
        ELSE 11
    END;


-- 6.4 Borrower leverage: average DTI and income by grade
SELECT
    GRADE,
    COUNT(*) AS Total_Loans,
    ROUND(AVG(ANNUAL_INCOME), 0) AS Avg_Annual_Income,
    ROUND(AVG(DTI) * 100, 2) AS Avg_DTI_Pct,
    ROUND(AVG(LOAN_AMOUNT), 0) AS Avg_Loan_Amount,
    ROUND(AVG(INT_RATE) * 100, 2) AS Avg_Interest_Rate_Pct
FROM financial_loan_data
GROUP BY GRADE
ORDER BY GRADE;


-- ============================================================================
-- SECTION 7: PROFITABILITY / REALIZED ACCOUNTING ROI
-- ============================================================================

-- 7.1 Overall resolved-loan accounting ROI
SELECT
    SUM(LOAN_AMOUNT) AS Total_Funded,
    SUM(TOTAL_PAYMENT) AS Total_Received,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off');


-- 7.2 Accounting ROI by grade
SELECT
    GRADE,
    COUNT(*) AS Resolved_Loans,
    SUM(LOAN_AMOUNT) AS Total_Funded,
    SUM(TOTAL_PAYMENT) AS Total_Received,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY GRADE
ORDER BY GRADE;


-- 7.3 Accounting ROI by purpose
SELECT
    PURPOSE,
    COUNT(*) AS Resolved_Loans,
    SUM(LOAN_AMOUNT) AS Total_Funded,
    SUM(TOTAL_PAYMENT) AS Total_Received,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY PURPOSE
ORDER BY Accounting_ROI_Pct ASC;


-- 7.4 Purposes with negative realized accounting ROI
SELECT
    PURPOSE,
    COUNT(*) AS Resolved_Loans,
    SUM(LOAN_AMOUNT) AS Total_Funded,
    SUM(TOTAL_PAYMENT) AS Total_Received,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY PURPOSE
HAVING SUM(TOTAL_PAYMENT - LOAN_AMOUNT) < 0
ORDER BY Accounting_ROI_Pct ASC;


-- ============================================================================
-- SECTION 8: RISK-RETURN MATRIX
-- ============================================================================

-- 8.1 Grade x term risk-return analysis
SELECT
    GRADE,
    TRIM(TERM) AS Loan_Term,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY GRADE, TRIM(TERM)
ORDER BY GRADE, Loan_Term;


-- 8.2 Purpose risk-return summary with material sample size
SELECT
    PURPOSE,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY PURPOSE
HAVING COUNT(*) >= 300
ORDER BY Default_Rate_Pct DESC, Accounting_ROI_Pct ASC;


-- 8.3 Grade risk-return ranking
WITH grade_stats AS (
    SELECT
        GRADE,
        COUNT(*) AS Resolved_Loans,
        ROUND(
            100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
            / COUNT(*), 2
        ) AS Default_Rate_Pct,
        ROUND(
            100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
        ) AS Accounting_ROI_Pct
    FROM financial_loan_data
    WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
    GROUP BY GRADE
)
SELECT
    *,
    DENSE_RANK() OVER (ORDER BY Default_Rate_Pct DESC) AS Risk_Rank,
    DENSE_RANK() OVER (ORDER BY Accounting_ROI_Pct DESC) AS ROI_Rank
FROM grade_stats
ORDER BY GRADE;


-- ============================================================================
-- SECTION 9: LOAN-SIZE DECILE ANALYSIS
-- ============================================================================

-- 9.1 Loan-size deciles on resolved loans
WITH resolved AS (
    SELECT
        ID,
        LOAN_AMOUNT,
        LOAN_STATUS,
        TOTAL_PAYMENT
    FROM financial_loan_data
    WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
), deciled AS (
    SELECT
        *,
        NTILE(10) OVER (ORDER BY LOAN_AMOUNT) AS Loan_Size_Decile
    FROM resolved
)
SELECT
    Loan_Size_Decile,
    COUNT(*) AS Resolved_Loans,
    MIN(LOAN_AMOUNT) AS Min_Loan_Amount,
    MAX(LOAN_AMOUNT) AS Max_Loan_Amount,
    ROUND(AVG(LOAN_AMOUNT), 2) AS Avg_Loan_Amount,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM deciled
GROUP BY Loan_Size_Decile
ORDER BY Loan_Size_Decile;


-- ============================================================================
-- SECTION 10: ILLUSTRATIVE LGD LOSS SCENARIO
-- ============================================================================

-- 10.1 Grade-level charged-off exposure under LGD = 45%
WITH assumptions AS (
    SELECT 0.45 AS LGD
)
SELECT
    GRADE,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN LOAN_AMOUNT ELSE 0 END) AS Charged_Off_Exposure,
    ROUND(
        SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN LOAN_AMOUNT * LGD ELSE 0 END), 0
    ) AS Illustrative_Loss_LGD45,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN LOAN_AMOUNT * LGD ELSE 0 END)
        / SUM(LOAN_AMOUNT), 2
    ) AS Illustrative_Loss_Rate_Pct
FROM financial_loan_data
CROSS JOIN assumptions
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY GRADE
ORDER BY GRADE;


-- 10.2 Purpose-level charged-off exposure under LGD = 45%
WITH assumptions AS (
    SELECT 0.45 AS LGD
)
SELECT
    PURPOSE,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN LOAN_AMOUNT ELSE 0 END) AS Charged_Off_Exposure,
    ROUND(
        SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN LOAN_AMOUNT * LGD ELSE 0 END), 0
    ) AS Illustrative_Loss_LGD45
FROM financial_loan_data
CROSS JOIN assumptions
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY PURPOSE
ORDER BY Illustrative_Loss_LGD45 DESC;


-- ============================================================================
-- SECTION 11: RISK-ADJUSTED PRICING VIEW
-- ============================================================================
-- This is an analytical comparison, not a production pricing model.
-- Observed resolved-loan default rate is multiplied by a 45% LGD scenario.
-- ============================================================================

WITH grade_stats AS (
    SELECT
        GRADE,
        COUNT(*) AS Resolved_Loans,
        ROUND(AVG(INT_RATE) * 100, 2) AS Avg_Interest_Rate_Pct,
        ROUND(
            100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
            / COUNT(*), 2
        ) AS Observed_Default_Rate_Pct,
        ROUND(
            100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
        ) AS Accounting_ROI_Pct
    FROM financial_loan_data
    WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
    GROUP BY GRADE
)
SELECT
    GRADE,
    Resolved_Loans,
    Avg_Interest_Rate_Pct,
    Observed_Default_Rate_Pct,
    ROUND(Observed_Default_Rate_Pct * 0.45, 2) AS Illustrative_Loss_Rate_Pct,
    Accounting_ROI_Pct,
    ROUND(
        Avg_Interest_Rate_Pct - (Observed_Default_Rate_Pct * 0.45), 2
    ) AS Rate_Minus_Illustrative_Loss_Pct
FROM grade_stats
ORDER BY GRADE;


-- ============================================================================
-- SECTION 12: ADVANCED SEGMENT COMPARISONS
-- ============================================================================

-- 12.1 Grade x DTI-band risk matrix
WITH base AS (
    SELECT
        GRADE,
        CASE
            WHEN DTI < 0.10 THEN '<10%'
            WHEN DTI < 0.20 THEN '10-20%'
            ELSE '20-30%'
        END AS DTI_Band,
        CASE
            WHEN DTI < 0.10 THEN 1
            WHEN DTI < 0.20 THEN 2
            ELSE 3
        END AS DTI_Sort,
        LOAN_STATUS,
        LOAN_AMOUNT
    FROM financial_loan_data
    WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
)
SELECT
    GRADE,
    DTI_Band,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount
FROM base
GROUP BY GRADE, DTI_Band, DTI_Sort
ORDER BY GRADE, DTI_Sort;


-- 12.2 Purpose x term risk matrix for material segments
SELECT
    PURPOSE,
    TRIM(TERM) AS Loan_Term,
    COUNT(*) AS Resolved_Loans,
    SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END) AS Defaults,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY PURPOSE, TRIM(TERM)
HAVING COUNT(*) >= 100
ORDER BY Default_Rate_Pct DESC, Resolved_Loans DESC;


-- 12.3 High-risk, material purpose segments
SELECT
    PURPOSE,
    COUNT(*) AS Resolved_Loans,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY PURPOSE
HAVING COUNT(*) >= 300
ORDER BY Default_Rate_Pct DESC, Funded_Amount DESC;


-- ============================================================================
-- SECTION 13: EXECUTIVE BUSINESS INSIGHTS
-- ============================================================================

-- 13.1 One-table grade risk / return summary
SELECT
    GRADE,
    COUNT(*) AS Resolved_Loans,
    ROUND(AVG(INT_RATE) * 100, 2) AS Avg_Interest_Rate_Pct,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY GRADE
ORDER BY GRADE;


-- 13.2 Key purpose-level risk / profitability table
SELECT
    PURPOSE,
    COUNT(*) AS Resolved_Loans,
    ROUND(
        100.0 * SUM(CASE WHEN LOAN_STATUS = 'Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS Default_Rate_Pct,
    SUM(LOAN_AMOUNT) AS Funded_Amount,
    SUM(TOTAL_PAYMENT - LOAN_AMOUNT) AS Net_Return,
    ROUND(
        100.0 * SUM(TOTAL_PAYMENT - LOAN_AMOUNT) / SUM(LOAN_AMOUNT), 2
    ) AS Accounting_ROI_Pct
FROM financial_loan_data
WHERE LOAN_STATUS IN ('Fully Paid', 'Charged Off')
GROUP BY PURPOSE
ORDER BY Accounting_ROI_Pct ASC, Default_Rate_Pct DESC;
