# HR-ANALYTICS
HR Analytics project using MySQL on 1,470 employee records to uncover why people leave. Includes data cleaning, 40 business-insight queries on attrition, pay, promotion, satisfaction, performance and tenure, plus a rule-based attrition risk score and replacement cost estimate to support data-driven retention decisions.
# HR_Analytics_Employee_Attrition

HR Analytics Project : Analyzed employee data of 1,470 employees to identify why people leave and which factors drive attrition using MySQL. Performed data cleaning, wrote 40 business-insight queries, and built an attrition risk score to support data-driven retention decisions.

## Overview

This project demonstrates an end-to-end HR Analytics workflow using SQL (MySQL). The objective is to analyze employee behavior, identify attrition drivers, and present actionable insights for HR and business leaders.

## Dataset

- HR Analytics employee dataset (1,480 rows, 38 columns)
- Contains employee demographics, job role, department, salary, satisfaction scores, performance rating, overtime, travel, tenure and attrition status
- Used for data cleaning, exploration and SQL business-insight analysis

## Tools & Technologies

- MySQL 8.0+ (CTEs, Window Functions, Views, CASE statements)
- MySQL Workbench
- Excel / CSV (source data)
- Power BI (optional dashboard)
- GitHub

## Project Steps

1. Create the database and table, then load the CSV data into MySQL.
2. Profile the data and check for duplicates, inconsistent values and missing values.
3. Clean the data using a view (`hr_clean`):
   - Removed 10 duplicate employee records (1,480 rows → 1,470)
   - Standardized `TravelRarely` to `Travel_Rarely`
   - Handled 57 blank values in `YearsWithCurrManager`
   - Dropped constant columns (EmployeeCount, StandardHours, Over18)
4. Analyze workforce overview (headcount, department, gender, age group).
5. Analyze attrition by department, job role, age, overtime, travel, marital status and distance.
6. Analyze compensation, salary slab, stock options and promotion lag.
7. Analyze satisfaction, work-life balance, performance and training.
8. Build an attrition risk score and estimate the cost of attrition.

## Business Questions Answered

- What is the overall attrition rate?
- Which departments and job roles have the highest attrition?
- Does overtime or frequent travel push employees to leave?
- Is there a gender pay gap within the same job level?
- Does low pay, no stock options or a long gap since promotion increase attrition?
- Are we losing our high performers?
- At what point in their tenure do employees leave?
- Which current employees are at the highest risk of leaving?
- What is the estimated replacement cost of attrition?

## Key Insights

- Overall attrition rate is about 16% (237 of 1,470 employees).
- Employees working overtime leave at 30.5% vs 10.4% for those who do not.
- Sales Representatives have the highest attrition of any role (about 40%).
- Employees aged 18-25 leave the most (about 36%).
- Employees earning up to 5k a month leave at 21.8% vs 3.8% for those earning above 15k.
- Frequent travellers and single employees show clearly higher attrition.
- The attrition risk score separates leavers from stayers: attrition is about 4% at low scores and above 60% at high scores.

## Results

- Identified the main drivers of employee attrition.
- Built a rule-based risk score to flag current employees likely to leave.
- Generated actionable recommendations for retention, pay review and workload balance.

## How to Run

1. Clone this repository.
2. Open MySQL Workbench and connect to your MySQL server.
3. Open `SQL/HR_Analytics_Business_Insights.sql`.
4. Update the CSV file path in the `LOAD DATA LOCAL INFILE` statement.
5. Run the script section by section to view each business insight.

## Project Structure

```
├── Dataset/
│   └── HR_Analytics.csv
├── SQL/
│   └── HR_Analytics_Business_Insights.sql
└── README.md
```

## Skills Demonstrated

- Data Cleaning
- Exploratory Data Analysis (EDA)
- SQL Querying (Joins, CTEs, Window Functions, Views)
- KPI & Metric Design
- Attrition & Risk Analysis
- Business Insight Generation
