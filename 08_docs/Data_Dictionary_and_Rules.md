# Data Dictionary and Modeling Rules

## Key fields

| Field | Meaning | Use |
|---|---|---|
| `ID` | Loan identifier | QA only; not a model feature |
| `ISSUE_DATE` | Issue-date field in the curated extract | Trend/cohort analysis; chronological split within this dataset |
| `LOAN_STATUS` | Fully Paid / Charged Off / Current | Outcome / filters |
| `LOAN_AMOUNT` | Original principal | Portfolio exposure / model feature |
| `TOTAL_PAYMENT` | Total amount repaid to date | Retrospective ROI only; **never a predictive feature** |
| `INT_RATE` | Loan interest rate | Portfolio KPI / lender-assisted model feature |
| `DTI` | Debt-to-income ratio stored as decimal | Risk segmentation / model feature |
| `ANNUAL_INCOME` | Borrower annual income | Model / segmentation |
| `GRADE`, `SUB_GRADE` | Lender risk grades | Segmentation / lender-assisted model |
| `TERM` | 36 or 60 months | Segmentation / model |
| `PURPOSE` | Loan purpose | Segmentation / model |
| `HOME_OWNERSHIP` | Borrower housing status | Segmentation / model |
| `VERIFICATION_STATUS` | Income verification category | Model / segmentation |

## Metric definitions

### Charged-off share of all loans
`Charged Off / All Loans = 5,333 / 38,576 = 13.82%`

### Default rate among resolved loans
Current loans have no final outcome and are excluded:
`Default Rate = 5,333 / (32,145 + 5,333) = 14.23%`

### Realized accounting ROI
For resolved loans only:
`ROI = (TOTAL_PAYMENT - LOAN_AMOUNT) / LOAN_AMOUNT`

This is a simplified retrospective accounting return. It is **not** IRR and does not model the time value of money, servicing costs, or cost of capital.

## ML leakage rule

Only information available at or near origination is allowed into the predictive feature set. The following are excluded from modeling:
- `TOTAL_PAYMENT`
- `LAST_PAYMENT_DATE`
- `NEXT_PAYMENT_DATE`
- `LAST_CREDIT_PULL_DATE`
- `LOAN_STATUS`
- identifiers

`TOTAL_PAYMENT` is used only for historical profitability analysis.
