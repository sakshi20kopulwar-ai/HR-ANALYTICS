/* =====================================================================
   HR ANALYTICS – BUSINESS INSIGHTS (MySQL 8.0+)
   Dataset : HR_Analytics.csv  (1,480 rows, 38 columns)
   Sections:
     0. Setup  – database, table, CSV load
     1. Data cleaning view (hr_clean)
     2. Workforce overview
     3. Attrition analysis
     4. Compensation & promotion
     5. Satisfaction & work-life
     6. Performance & training
     7. Tenure & experience
     8. Advanced insights (window functions, risk scoring)
   Data notes found while profiling the file:
     - 1,480 rows but only 1,470 unique EmpID  -> 10 duplicate rows
     - BusinessTravel has both 'Travel_Rarely' and 'TravelRarely'
     - YearsWithCurrManager has 57 blanks
     - EmployeeCount, StandardHours, Over18 are constants (no analytic value)
   ===================================================================== */


/* =====================================================================
   0. SETUP
   ===================================================================== */
CREATE DATABASE IF NOT EXISTS hr_analytics;
USE hr_analytics;

DROP TABLE IF EXISTS hr_raw;
CREATE TABLE hr_raw (
    EmpID                    VARCHAR(10),
    Age                      INT,
    AgeGroup                 VARCHAR(10),
    Attrition                VARCHAR(3),
    BusinessTravel           VARCHAR(25),
    DailyRate                INT,
    Department               VARCHAR(40),
    DistanceFromHome         INT,
    Education                INT,          -- 1 Below College, 2 College, 3 Bachelor, 4 Master, 5 Doctor
    EducationField           VARCHAR(30),
    EmployeeCount            INT,
    EmployeeNumber           INT,
    EnvironmentSatisfaction  INT,          -- 1 Low ... 4 Very High
    Gender                   VARCHAR(10),
    HourlyRate               INT,
    JobInvolvement           INT,
    JobLevel                 INT,
    JobRole                  VARCHAR(40),
    JobSatisfaction          INT,
    MaritalStatus            VARCHAR(15),
    MonthlyIncome            INT,
    SalarySlab               VARCHAR(10),
    MonthlyRate              INT,
    NumCompaniesWorked       INT,
    Over18                   CHAR(1),
    OverTime                 VARCHAR(3),
    PercentSalaryHike        INT,
    PerformanceRating        INT,
    RelationshipSatisfaction INT,
    StandardHours            INT,
    StockOptionLevel         INT,
    TotalWorkingYears        INT,
    TrainingTimesLastYear    INT,
    WorkLifeBalance          INT,          -- 1 Bad ... 4 Best
    YearsAtCompany           INT,
    YearsInCurrentRole       INT,
    YearsSinceLastPromotion  INT,
    YearsWithCurrManager     DECIMAL(5,1)
);

/* Update the path to where HR_Analytics.csv is stored on your machine.
   If you get error 3948 / 1148, enable it first:  SET GLOBAL local_infile = 1;
   (and connect with --local-infile=1)                                      */
LOAD DATA LOCAL INFILE 'C:/path/to/HR_Analytics.csv'
INTO TABLE hr_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(EmpID, Age, AgeGroup, Attrition, BusinessTravel, DailyRate, Department,
 DistanceFromHome, Education, EducationField, EmployeeCount, EmployeeNumber,
 EnvironmentSatisfaction, Gender, HourlyRate, JobInvolvement, JobLevel, JobRole,
 JobSatisfaction, MaritalStatus, MonthlyIncome, SalarySlab, MonthlyRate,
 NumCompaniesWorked, Over18, OverTime, PercentSalaryHike, PerformanceRating,
 RelationshipSatisfaction, StandardHours, StockOptionLevel, TotalWorkingYears,
 TrainingTimesLastYear, WorkLifeBalance, YearsAtCompany, YearsInCurrentRole,
 YearsSinceLastPromotion, @YearsWithCurrManager)
SET YearsWithCurrManager = NULLIF(TRIM(REPLACE(@YearsWithCurrManager, '\r', '')), '');

-- Sanity check: expect 1480
SELECT COUNT(*) AS raw_rows, COUNT(DISTINCT EmpID) AS unique_employees FROM hr_raw;


/* =====================================================================
   1. DATA CLEANING VIEW
   - removes duplicate EmpIDs (keeps one row per employee)
   - fixes 'TravelRarely' -> 'Travel_Rarely'
   - drops constant / useless columns
   - adds readable labels for coded columns
   ===================================================================== */
DROP VIEW IF EXISTS hr_clean;
CREATE VIEW hr_clean AS
SELECT *
FROM (
    SELECT
        EmpID, Age, AgeGroup, Attrition,
        CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END           AS AttritionFlag,
        CASE WHEN BusinessTravel = 'TravelRarely' THEN 'Travel_Rarely'
             ELSE BusinessTravel END                            AS BusinessTravel,
        Department, DistanceFromHome, Education,
        CASE Education WHEN 1 THEN 'Below College' WHEN 2 THEN 'College'
                       WHEN 3 THEN 'Bachelor'      WHEN 4 THEN 'Master'
                       WHEN 5 THEN 'Doctor' END                 AS EducationLevel,
        EducationField, EnvironmentSatisfaction, Gender, HourlyRate,
        JobInvolvement, JobLevel, JobRole, JobSatisfaction, MaritalStatus,
        MonthlyIncome, SalarySlab, NumCompaniesWorked, OverTime,
        PercentSalaryHike, PerformanceRating, RelationshipSatisfaction,
        StockOptionLevel, TotalWorkingYears, TrainingTimesLastYear,
        WorkLifeBalance, YearsAtCompany, YearsInCurrentRole,
        YearsSinceLastPromotion, YearsWithCurrManager,
        ROW_NUMBER() OVER (PARTITION BY EmpID ORDER BY EmployeeNumber) AS rn
    FROM hr_raw
) t
WHERE rn = 1;

SELECT COUNT(*) AS clean_rows FROM hr_clean;   -- expect 1470


/* =====================================================================
   2. WORKFORCE OVERVIEW
   ===================================================================== */

-- Q1. What is the overall headcount, attrition count and attrition rate?
SELECT COUNT(*)                                    AS total_employees,
       SUM(AttritionFlag)                          AS employees_left,
       COUNT(*) - SUM(AttritionFlag)               AS active_employees,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean;

-- Q2. Headcount and share of workforce by department
SELECT Department,
       COUNT(*) AS headcount,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_workforce
FROM hr_clean
GROUP BY Department
ORDER BY headcount DESC;

-- Q3. Gender split overall and by department
SELECT Department, Gender, COUNT(*) AS headcount,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY Department), 2) AS pct_within_dept
FROM hr_clean
GROUP BY Department, Gender
ORDER BY Department, Gender;

-- Q4. Age-group distribution of the workforce
SELECT AgeGroup, COUNT(*) AS headcount,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_workforce
FROM hr_clean
GROUP BY AgeGroup
ORDER BY AgeGroup;

-- Q5. Employee profile by job role (headcount, avg age, avg income, avg tenure)
SELECT JobRole,
       COUNT(*)                         AS headcount,
       ROUND(AVG(Age), 1)               AS avg_age,
       ROUND(AVG(MonthlyIncome), 0)     AS avg_monthly_income,
       ROUND(AVG(YearsAtCompany), 1)    AS avg_tenure_years
FROM hr_clean
GROUP BY JobRole
ORDER BY headcount DESC;


/* =====================================================================
   3. ATTRITION ANALYSIS  (who is leaving and why?)
   ===================================================================== */

-- Q6. Which departments have the highest attrition?
SELECT Department,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY Department
ORDER BY attrition_rate_pct DESC;

-- Q7. Which job roles have the highest attrition?
SELECT JobRole,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY JobRole
ORDER BY attrition_rate_pct DESC;

-- Q8. Attrition by age group – are younger employees leaving more?
SELECT AgeGroup,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY AgeGroup
ORDER BY AgeGroup;

-- Q9. Does overtime drive attrition?
SELECT OverTime,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY OverTime;

-- Q10. Attrition by business travel frequency
SELECT BusinessTravel,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY BusinessTravel
ORDER BY attrition_rate_pct DESC;

-- Q11. Attrition by marital status and gender
SELECT MaritalStatus, Gender,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY MaritalStatus, Gender
ORDER BY attrition_rate_pct DESC;

-- Q12. Does commute distance affect attrition?
SELECT CASE WHEN DistanceFromHome <= 5  THEN '1. 0-5 km'
            WHEN DistanceFromHome <= 10 THEN '2. 6-10 km'
            WHEN DistanceFromHome <= 20 THEN '3. 11-20 km'
            ELSE '4. 20+ km' END AS distance_band,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY distance_band
ORDER BY distance_band;

-- Q13. Attrition by education level and field
SELECT EducationLevel,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY Education, EducationLevel
ORDER BY Education;

SELECT EducationField,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY EducationField
ORDER BY attrition_rate_pct DESC;

-- Q14. Attrition by number of previous companies worked (job-hopping behaviour)
SELECT NumCompaniesWorked,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY NumCompaniesWorked
ORDER BY NumCompaniesWorked;

-- Q15. Compare the average profile of leavers vs. stayers
SELECT Attrition,
       COUNT(*)                              AS headcount,
       ROUND(AVG(Age), 1)                    AS avg_age,
       ROUND(AVG(MonthlyIncome), 0)          AS avg_income,
       ROUND(AVG(YearsAtCompany), 1)         AS avg_tenure,
       ROUND(AVG(DistanceFromHome), 1)       AS avg_distance,
       ROUND(AVG(JobSatisfaction), 2)        AS avg_job_satisfaction,
       ROUND(AVG(WorkLifeBalance), 2)        AS avg_work_life_balance,
       ROUND(AVG(YearsSinceLastPromotion), 2) AS avg_yrs_since_promotion
FROM hr_clean
GROUP BY Attrition;


/* =====================================================================
   4. COMPENSATION & PROMOTION
   ===================================================================== */

-- Q16. Average, min and max monthly income by department and job role
SELECT Department, JobRole,
       COUNT(*)                     AS headcount,
       ROUND(AVG(MonthlyIncome), 0) AS avg_income,
       MIN(MonthlyIncome)           AS min_income,
       MAX(MonthlyIncome)           AS max_income
FROM hr_clean
GROUP BY Department, JobRole
ORDER BY Department, avg_income DESC;

-- Q17. Is there a gender pay gap within the same job level?
SELECT JobLevel,
       ROUND(AVG(CASE WHEN Gender = 'Male'   THEN MonthlyIncome END), 0) AS avg_income_male,
       ROUND(AVG(CASE WHEN Gender = 'Female' THEN MonthlyIncome END), 0) AS avg_income_female,
       ROUND(100.0 * (AVG(CASE WHEN Gender = 'Female' THEN MonthlyIncome END)
                    - AVG(CASE WHEN Gender = 'Male'   THEN MonthlyIncome END))
             / AVG(CASE WHEN Gender = 'Male' THEN MonthlyIncome END), 2) AS female_vs_male_pct_diff
FROM hr_clean
GROUP BY JobLevel
ORDER BY JobLevel;

-- Q18. Attrition by salary slab – does low pay push people out?
SELECT SalarySlab,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY SalarySlab
ORDER BY CASE SalarySlab WHEN 'Upto 5k' THEN 1 WHEN '5k-10k' THEN 2
                         WHEN '10k-15k' THEN 3 ELSE 4 END;

-- Q19. Does stock option level improve retention?
SELECT StockOptionLevel,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY StockOptionLevel
ORDER BY StockOptionLevel;

-- Q20. Are employees stuck? Promotion lag vs. attrition
SELECT CASE WHEN YearsSinceLastPromotion = 0  THEN '1. Promoted this year'
            WHEN YearsSinceLastPromotion <= 2 THEN '2. 1-2 years'
            WHEN YearsSinceLastPromotion <= 5 THEN '3. 3-5 years'
            ELSE '4. 6+ years' END AS time_since_promotion,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY time_since_promotion
ORDER BY time_since_promotion;

-- Q21. Does a higher salary hike reduce attrition?
SELECT CASE WHEN PercentSalaryHike < 13 THEN '1. 11-12%'
            WHEN PercentSalaryHike < 16 THEN '2. 13-15%'
            WHEN PercentSalaryHike < 20 THEN '3. 16-19%'
            ELSE '4. 20%+' END AS hike_band,
       COUNT(*)                   AS headcount,
       ROUND(AVG(MonthlyIncome), 0) AS avg_income,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY hike_band
ORDER BY hike_band;

-- Q22. Top 10 highest-paid employees and bottom 10 lowest-paid (for pay review)
(SELECT 'Top 10' AS grp, EmpID, JobRole, JobLevel, MonthlyIncome, Attrition
 FROM hr_clean ORDER BY MonthlyIncome DESC LIMIT 10)
UNION ALL
(SELECT 'Bottom 10', EmpID, JobRole, JobLevel, MonthlyIncome, Attrition
 FROM hr_clean ORDER BY MonthlyIncome ASC LIMIT 10);


/* =====================================================================
   5. SATISFACTION & WORK-LIFE
   ===================================================================== */

-- Q23. Average satisfaction scores by department
SELECT Department,
       ROUND(AVG(JobSatisfaction), 2)          AS job_satisfaction,
       ROUND(AVG(EnvironmentSatisfaction), 2)  AS environment_satisfaction,
       ROUND(AVG(RelationshipSatisfaction), 2) AS relationship_satisfaction,
       ROUND(AVG(WorkLifeBalance), 2)          AS work_life_balance,
       ROUND(AVG(JobInvolvement), 2)           AS job_involvement
FROM hr_clean
GROUP BY Department;

-- Q24. Attrition rate by job satisfaction level (1 = Low … 4 = Very High)
SELECT JobSatisfaction,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY JobSatisfaction
ORDER BY JobSatisfaction;

-- Q25. Attrition rate by work-life balance and by environment satisfaction
SELECT 'WorkLifeBalance' AS metric, WorkLifeBalance AS score,
       COUNT(*) AS headcount,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean GROUP BY WorkLifeBalance
UNION ALL
SELECT 'EnvironmentSatisfaction', EnvironmentSatisfaction,
       COUNT(*),
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2)
FROM hr_clean GROUP BY EnvironmentSatisfaction
ORDER BY metric, score;

-- Q26. Which job roles are the least satisfied (and still have high headcount)?
SELECT JobRole,
       COUNT(*)                          AS headcount,
       ROUND(AVG(JobSatisfaction), 2)    AS avg_job_satisfaction,
       ROUND(AVG(WorkLifeBalance), 2)    AS avg_wlb,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY JobRole
ORDER BY avg_job_satisfaction ASC;


/* =====================================================================
   6. PERFORMANCE & TRAINING
   ===================================================================== */

-- Q27. Performance rating distribution and average hike by rating
SELECT PerformanceRating,
       COUNT(*)                          AS headcount,
       ROUND(AVG(PercentSalaryHike), 2)  AS avg_salary_hike_pct,
       ROUND(AVG(MonthlyIncome), 0)      AS avg_income,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY PerformanceRating
ORDER BY PerformanceRating;

-- Q28. Are we losing high performers? (rating 4 who left, by department)
SELECT Department,
       COUNT(*)                   AS high_performers,
       SUM(AttritionFlag)         AS high_performers_left,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
WHERE PerformanceRating = 4
GROUP BY Department
ORDER BY attrition_rate_pct DESC;

-- Q29. Does training reduce attrition?
SELECT TrainingTimesLastYear,
       COUNT(*)                   AS headcount,
       ROUND(AVG(PerformanceRating), 2) AS avg_performance,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY TrainingTimesLastYear
ORDER BY TrainingTimesLastYear;


/* =====================================================================
   7. TENURE & EXPERIENCE
   ===================================================================== */

-- Q30. When do employees leave? Attrition by tenure band
SELECT CASE WHEN YearsAtCompany <= 1  THEN '1. 0-1 yr'
            WHEN YearsAtCompany <= 3  THEN '2. 2-3 yrs'
            WHEN YearsAtCompany <= 5  THEN '3. 4-5 yrs'
            WHEN YearsAtCompany <= 10 THEN '4. 6-10 yrs'
            ELSE '5. 10+ yrs' END AS tenure_band,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY tenure_band
ORDER BY tenure_band;

-- Q31. Does a long time with the same manager improve retention?
SELECT CASE WHEN YearsWithCurrManager IS NULL THEN '0. Unknown'
            WHEN YearsWithCurrManager <= 1    THEN '1. 0-1 yr'
            WHEN YearsWithCurrManager <= 3    THEN '2. 2-3 yrs'
            WHEN YearsWithCurrManager <= 6    THEN '3. 4-6 yrs'
            ELSE '4. 7+ yrs' END AS time_with_manager,
       COUNT(*)                   AS headcount,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
GROUP BY time_with_manager
ORDER BY time_with_manager;

-- Q32. Average tenure and experience by job level
SELECT JobLevel,
       COUNT(*)                          AS headcount,
       ROUND(AVG(TotalWorkingYears), 1)  AS avg_total_experience,
       ROUND(AVG(YearsAtCompany), 1)     AS avg_tenure,
       ROUND(AVG(YearsInCurrentRole), 1) AS avg_years_in_role,
       ROUND(AVG(MonthlyIncome), 0)      AS avg_income
FROM hr_clean
GROUP BY JobLevel
ORDER BY JobLevel;

-- Q33. Early-career attrition: employees who left within 3 years, by job role
SELECT JobRole,
       COUNT(*)                   AS left_within_3_yrs
FROM hr_clean
WHERE Attrition = 'Yes' AND YearsAtCompany <= 3
GROUP BY JobRole
ORDER BY left_within_3_yrs DESC;


/* =====================================================================
   8. ADVANCED INSIGHTS
   ===================================================================== */

-- Q34. Rank job roles by attrition rate within each department
SELECT Department, JobRole, headcount, attrition_rate_pct,
       RANK() OVER (PARTITION BY Department ORDER BY attrition_rate_pct DESC) AS rank_in_dept
FROM (
    SELECT Department, JobRole, COUNT(*) AS headcount,
           ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
    FROM hr_clean
    GROUP BY Department, JobRole
) x
ORDER BY Department, rank_in_dept;

-- Q35. Compare each employee's income to their job-role average
SELECT EmpID, JobRole, MonthlyIncome,
       ROUND(AVG(MonthlyIncome) OVER (PARTITION BY JobRole), 0) AS role_avg_income,
       ROUND(100.0 * (MonthlyIncome - AVG(MonthlyIncome) OVER (PARTITION BY JobRole))
             / AVG(MonthlyIncome) OVER (PARTITION BY JobRole), 1) AS pct_vs_role_avg,
       Attrition
FROM hr_clean
ORDER BY pct_vs_role_avg ASC
LIMIT 25;

-- Q36. Hidden "double-risk" group: overtime + low pay slab + frequent travel
SELECT COUNT(*) AS headcount,
       SUM(AttritionFlag) AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM hr_clean
WHERE OverTime = 'Yes'
  AND SalarySlab = 'Upto 5k'
  AND BusinessTravel = 'Travel_Frequently';

-- Q37. Attrition-risk score for CURRENT employees (rule-based, higher = riskier)
--      Each risk factor found in the analysis above adds 1 point.
SELECT EmpID, Department, JobRole, MonthlyIncome,
       (OverTime = 'Yes')
     + (BusinessTravel = 'Travel_Frequently')
     + (JobSatisfaction <= 2)
     + (WorkLifeBalance <= 2)
     + (EnvironmentSatisfaction <= 2)
     + (SalarySlab = 'Upto 5k')
     + (StockOptionLevel = 0)
     + (YearsSinceLastPromotion >= 4)
     + (DistanceFromHome > 15)
     + (MaritalStatus = 'Single')
     + (Age <= 30)                                   AS risk_score
FROM hr_clean
WHERE Attrition = 'No'
ORDER BY risk_score DESC, MonthlyIncome ASC
LIMIT 25;

-- Q38. Does the risk score actually separate leavers from stayers? (model validation)
SELECT risk_score,
       COUNT(*)                   AS headcount,
       SUM(AttritionFlag)         AS left_company,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_rate_pct
FROM (
    SELECT AttritionFlag,
           (OverTime = 'Yes') + (BusinessTravel = 'Travel_Frequently')
         + (JobSatisfaction <= 2) + (WorkLifeBalance <= 2)
         + (EnvironmentSatisfaction <= 2) + (SalarySlab = 'Upto 5k')
         + (StockOptionLevel = 0) + (YearsSinceLastPromotion >= 4)
         + (DistanceFromHome > 15) + (MaritalStatus = 'Single')
         + (Age <= 30) AS risk_score
    FROM hr_clean
) s
GROUP BY risk_score
ORDER BY risk_score;

-- Q39. Estimated annual cost of attrition (assume replacement cost = 6 months' salary)
SELECT Department,
       SUM(AttritionFlag)                                   AS employees_left,
       ROUND(SUM(CASE WHEN AttritionFlag = 1 THEN MonthlyIncome * 6 END), 0) AS est_replacement_cost
FROM hr_clean
GROUP BY Department
ORDER BY est_replacement_cost DESC;

-- Q40. One-page executive KPI summary by department
SELECT Department,
       COUNT(*)                                        AS headcount,
       ROUND(100.0 * SUM(AttritionFlag) / COUNT(*), 2) AS attrition_pct,
       ROUND(AVG(MonthlyIncome), 0)                    AS avg_income,
       ROUND(AVG(JobSatisfaction), 2)                  AS avg_job_sat,
       ROUND(AVG(WorkLifeBalance), 2)                  AS avg_wlb,
       ROUND(100.0 * SUM(OverTime = 'Yes') / COUNT(*), 2) AS overtime_pct,
       ROUND(AVG(YearsAtCompany), 1)                   AS avg_tenure,
       ROUND(AVG(PerformanceRating), 2)                AS avg_performance
FROM hr_clean
GROUP BY Department
ORDER BY attrition_pct DESC;

/* ======================== END OF SCRIPT ======================== */
