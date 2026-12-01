-- ============================================================
-- MERIDIAN BANK
-- CUSTOMER CHURN & SEGMENTATION ANALYSIS
-- SQL ANALYSIS SUBMISSION
--
-- Objective:
-- Identify customer segments associated with churn and develop
-- evidence-based insights for customer retention.
--
-- Database: meridian_churn_analysis
-- Table: bank_customers
-- ============================================================
-- 1. BASELINE CHURN DISTRIBUTION

SELECT
    churned,
    COUNT(*) AS customer_count
FROM bank_customers
GROUP BY churned
ORDER BY customer_count DESC;

-- 2. BASELINE CHURN RATE

SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS churn_rate_percentage
FROM bank_customers;

-- 3. PORTFOLIO CHURN BENCHMARK
-- Calculates the portfolio baseline and exact high/low thresholds.

WITH baseline AS (
    SELECT
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / COUNT(*) AS portfolio_churn_rate
    FROM bank_customers
)

SELECT
    'Actual Portfolio Churn' AS benchmark_type,
    ROUND(portfolio_churn_rate, 3) AS churn_percentage
FROM baseline

UNION ALL

SELECT
    'High Churn Benchmark',
    ROUND(portfolio_churn_rate * 1.5, 3)
FROM baseline

UNION ALL

SELECT
    'Low Churn Benchmark',
    ROUND(portfolio_churn_rate * 0.6, 3)
FROM baseline;

-- 3.1 DATASET COLUMN INSPECTION

SELECT column_name
FROM information_schema.columns
WHERE table_name = 'bank_customers'
ORDER BY ordinal_position;

-- 4. BUCKETING / ATTRIBUTE PREPARATION
-- 4.1 AGE, INCOME, TENURE & CREDIT LIMIT
WITH customer_buckets AS (
    SELECT
        customer_id,
        churned,

        -- 1. AGE
        CASE
            WHEN age < 30 THEN 'Below 30'
            WHEN age BETWEEN 30 AND 39 THEN '30-39'
            WHEN age BETWEEN 40 AND 49 THEN '40-49'
            WHEN age BETWEEN 50 AND 59 THEN '50-59'
            ELSE '60+'
        END AS age_bucket,

        -- 2. INCOME
        CASE
            WHEN income <= 30000 THEN 'Up to 30K'
            WHEN income <= 60000 THEN '30K-60K'
            WHEN income <= 100000 THEN '60K-100K'
            WHEN income <= 150000 THEN '100K-150K'
            ELSE 'Above 150K'
        END AS income_bucket,

        -- 3. ACCOUNT TENURE
        CASE
            WHEN account_age_months < 12 THEN 'Below 12 Months'
            WHEN account_age_months < 36 THEN '12-35 Months'
            WHEN account_age_months < 60 THEN '36-59 Months'
            WHEN account_age_months < 120 THEN '60-119 Months'
            ELSE '120+ Months'
        END AS tenure_bucket,

        -- 4. CREDIT LIMIT
        CASE
            WHEN credit_limit <= 5000 THEN 'Up to 5K'
            WHEN credit_limit <= 15000 THEN '5K-15K'
            WHEN credit_limit <= 30000 THEN '15K-30K'
            ELSE 'Above 30K'
        END AS credit_limit_bucket,

        -- 5. PAYMENT DELAYS
        CASE
            WHEN payment_delay_count = 0 THEN '0 Delays'
            WHEN payment_delay_count = 1 THEN '1 Delay'
            WHEN payment_delay_count = 2 THEN '2 Delays'
            ELSE '3+ Delays'
        END AS payment_delay_bucket,

        -- 6. APP LOGINS
        CASE
            WHEN app_logins_monthly <= 4 THEN '0-4 Logins'
            WHEN app_logins_monthly <= 9 THEN '5-9 Logins'
            WHEN app_logins_monthly <= 19 THEN '10-19 Logins'
            ELSE '20+ Logins'
        END AS app_login_bucket,

        -- 7. CUSTOMER SERVICE CALLS
        CASE
            WHEN customer_service_calls = 0 THEN '0 Calls'
            WHEN customer_service_calls = 1 THEN '1 Call'
            WHEN customer_service_calls = 2 THEN '2 Calls'
            ELSE '3+ Calls'
        END AS service_call_bucket,

        -- 8. COMPLAINTS
        CASE
            WHEN complaints_count = 0 THEN '0 Complaints'
            WHEN complaints_count = 1 THEN '1 Complaint'
            WHEN complaints_count = 2 THEN '2 Complaints'
            ELSE '3+ Complaints'
        END AS complaint_bucket,

        -- 9. ENGAGEMENT SCORE
        CASE
            WHEN engagement_score <= 25 THEN 'Low Engagement'
            WHEN engagement_score <= 50 THEN 'Moderate Engagement'
            WHEN engagement_score <= 75 THEN 'High Engagement'
            ELSE 'Very High Engagement'
        END AS engagement_bucket,

        -- 10. FINANCIAL STRESS SCORE
        CASE
            WHEN financial_stress_score <= 25 THEN 'Low Stress'
            WHEN financial_stress_score <= 50 THEN 'Moderate Stress'
            WHEN financial_stress_score <= 75 THEN 'High Stress'
            ELSE 'Very High Stress'
        END AS financial_stress_bucket

    FROM bank_customers
),

attribute_analysis AS (

    SELECT 'Age' AS attribute, age_bucket AS category, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'Income', income_bucket, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'Account Tenure', tenure_bucket, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'Credit Limit', credit_limit_bucket, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'Payment Delays', payment_delay_bucket, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'App Logins', app_login_bucket, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'Customer Service Calls', service_call_bucket, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'Complaints', complaint_bucket, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'Engagement Score', engagement_bucket, churned
    FROM customer_buckets

    UNION ALL

    SELECT 'Financial Stress', financial_stress_bucket, churned
    FROM customer_buckets
)

SELECT
    attribute,
    category,
    COUNT(*) AS total_customers,

    SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        AS churned_customers,

    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / COUNT(*),
        2
    ) AS churn_rate_percentage,

    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / (SELECT COUNT(*) FROM bank_customers WHERE churned = 1),
        2
    ) AS churn_share_percentage

FROM attribute_analysis
GROUP BY attribute, category
ORDER BY attribute, category;

-- 5.1 COMBINED SEGMENT: TENURE + CUSTOMER SERVICE CALLS
-- Analyses churn across account tenure and customer service contact combinations.

WITH customer_buckets AS (
    SELECT
        customer_id,
        churned,

        CASE
            WHEN account_age_months < 12 THEN 'Below 12 Months'
            WHEN account_age_months < 36 THEN '12-35 Months'
            WHEN account_age_months < 60 THEN '36-59 Months'
            WHEN account_age_months < 120 THEN '60-119 Months'
            ELSE '120+ Months'
        END AS tenure_bucket,

        CASE
            WHEN customer_service_calls = 0 THEN '0 Calls'
            WHEN customer_service_calls = 1 THEN '1 Call'
            WHEN customer_service_calls = 2 THEN '2 Calls'
            ELSE '3+ Calls'
        END AS contact_bucket

    FROM bank_customers
)

SELECT
    tenure_bucket,
    contact_bucket,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS churn_rate_percentage,
    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / (SELECT COUNT(*) FROM bank_customers WHERE churned = 1),
        2
    ) AS churn_share_percentage
FROM customer_buckets
GROUP BY tenure_bucket, contact_bucket
ORDER BY tenure_bucket, contact_bucket;

-- 5.2 COMBINED SEGMENT: COMPLAINTS + PAYMENT DELAYS
-- Analyses churn across complaint frequency and payment delay combinations.

WITH customer_buckets AS (
    SELECT
        customer_id,
        churned,

        CASE
            WHEN complaints_count = 0 THEN '0 Complaints'
            WHEN complaints_count = 1 THEN '1 Complaint'
            WHEN complaints_count = 2 THEN '2 Complaints'
            ELSE '3+ Complaints'
        END AS complaint_bucket,

        CASE
            WHEN payment_delay_count = 0 THEN '0 Delays'
            WHEN payment_delay_count = 1 THEN '1 Delay'
            WHEN payment_delay_count = 2 THEN '2 Delays'
            ELSE '3+ Delays'
        END AS payment_delay_bucket

    FROM bank_customers
)

SELECT
    complaint_bucket,
    payment_delay_bucket,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS churn_rate_percentage,
    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / (SELECT COUNT(*) FROM bank_customers WHERE churned = 1),
        2
    ) AS churn_share_percentage
FROM customer_buckets
GROUP BY complaint_bucket, payment_delay_bucket
ORDER BY complaint_bucket, payment_delay_bucket;

-- 5.3 COMBINED SEGMENT: CARD TYPE + ACCOUNT TENURE
-- Analyses churn across card types and account tenure combinations.

WITH customer_buckets AS (
    SELECT
        customer_id,
        churned,
        card_type,

        CASE
            WHEN account_age_months < 12 THEN 'Below 12 Months'
            WHEN account_age_months < 36 THEN '12-35 Months'
            WHEN account_age_months < 60 THEN '36-59 Months'
            WHEN account_age_months < 120 THEN '60-119 Months'
            ELSE '120+ Months'
        END AS tenure_bucket

    FROM bank_customers
)

SELECT
    card_type,
    tenure_bucket,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS churn_rate_percentage,
    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / (SELECT COUNT(*) FROM bank_customers WHERE churned = 1),
        2
    ) AS churn_share_percentage
FROM customer_buckets
GROUP BY card_type, tenure_bucket
ORDER BY card_type, tenure_bucket;
-- 6. HIGH- AND LOW-CHURN SEGMENT SHORTLIST
-- Identifies the selected high- and low-churn customer segments.

WITH segmented_customers AS (
    SELECT
        customer_id,
        churned,

        CASE
            WHEN utilization_ratio >= 0.30 AND utilization_ratio <= 0.60
                THEN '30-60% Utilization'
            WHEN utilization_ratio < 0.30
                THEN 'Below 30% Utilization'
            ELSE 'Other Utilization'
        END AS utilization_bucket,

        CASE
            WHEN customer_service_calls = 0 THEN '0 Contacts'
            WHEN customer_service_calls = 1 THEN '1 Contact'
            WHEN customer_service_calls = 2 THEN '2 Contacts'
            ELSE '3+ Contacts'
        END AS contact_bucket

    FROM bank_customers
),

selected_segments AS (
    SELECT
        *,
        CASE
            WHEN utilization_bucket = '30-60% Utilization'
                 AND contact_bucket = '3+ Contacts'
                THEN 'High Churn Segment'

            WHEN utilization_bucket = 'Below 30% Utilization'
                 AND contact_bucket = '0 Contacts'
                THEN 'Low Churn Segment'
        END AS segment_name
    FROM segmented_customers
    WHERE
        (utilization_bucket = '30-60% Utilization'
         AND contact_bucket = '3+ Contacts')
        OR
        (utilization_bucket = 'Below 30% Utilization'
         AND contact_bucket = '0 Contacts')
)

SELECT
    segment_name,
    utilization_bucket,
    contact_bucket,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) AS churned_customers,

    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS churn_rate_percentage,

    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / (SELECT COUNT(*) FROM bank_customers WHERE churned = 1),
        2
    ) AS churn_share_percentage,

    ROUND(
        100.0 * COUNT(*)
        / (SELECT COUNT(*) FROM bank_customers),
        2
    ) AS customer_base_share_percentage

FROM selected_segments
GROUP BY segment_name, utilization_bucket, contact_bucket
ORDER BY segment_name;

-- 7. ACTUAL COMPARISON
-- Compares the average characteristics of the shortlisted
-- high-churn and low-churn customer segments.

WITH customer_profiles AS (
    SELECT
        *,
        CASE
            WHEN utilization_ratio >= 0.30
                 AND utilization_ratio <= 0.60
                 AND customer_service_calls >= 3
                THEN 'High Churn Profile'

            WHEN utilization_ratio < 0.30
                 AND customer_service_calls = 0
                THEN 'Low Churn Profile'
        END AS profile
    FROM bank_customers
),

profile_comparison AS (
    SELECT
        profile,
        COUNT(*) AS customer_count,
        AVG(age) AS avg_age,
        AVG(account_age_months) AS avg_tenure_months,
        AVG(income) AS avg_income,
        AVG(credit_limit) AS avg_credit_limit,
        AVG(utilization_ratio) AS avg_utilization,
        AVG(customer_service_calls) AS avg_contacts,
        AVG(financial_stress_score) AS avg_financial_stress
    FROM customer_profiles
    WHERE profile IS NOT NULL
    GROUP BY profile
)

SELECT
    'Age' AS attribute,
    ROUND(MAX(avg_age) FILTER (WHERE profile = 'High Churn Profile'), 2) AS high_churn,
    ROUND(MAX(avg_age) FILTER (WHERE profile = 'Low Churn Profile'), 2) AS low_churn

FROM profile_comparison

UNION ALL

SELECT
    'Tenure (Months)',
    ROUND(MAX(avg_tenure_months) FILTER (WHERE profile = 'High Churn Profile'), 2),
    ROUND(MAX(avg_tenure_months) FILTER (WHERE profile = 'Low Churn Profile'), 2)
FROM profile_comparison

UNION ALL

SELECT
    'Income',
    ROUND(MAX(avg_income) FILTER (WHERE profile = 'High Churn Profile'), 2),
    ROUND(MAX(avg_income) FILTER (WHERE profile = 'Low Churn Profile'), 2)
FROM profile_comparison

UNION ALL

SELECT
    'Credit Limit',
    ROUND(MAX(avg_credit_limit) FILTER (WHERE profile = 'High Churn Profile'), 2),
    ROUND(MAX(avg_credit_limit) FILTER (WHERE profile = 'Low Churn Profile'), 2)
FROM profile_comparison

UNION ALL

SELECT
    'Utilization',
    ROUND(MAX(avg_utilization) FILTER (WHERE profile = 'High Churn Profile'), 4),
    ROUND(MAX(avg_utilization) FILTER (WHERE profile = 'Low Churn Profile'), 4)
FROM profile_comparison

UNION ALL

SELECT
    'Contacts',
    ROUND(MAX(avg_contacts) FILTER (WHERE profile = 'High Churn Profile'), 2),
    ROUND(MAX(avg_contacts) FILTER (WHERE profile = 'Low Churn Profile'), 2)
FROM profile_comparison

UNION ALL

SELECT
    'Financial Stress Score',
    ROUND(MAX(avg_financial_stress) FILTER (WHERE profile = 'High Churn Profile'), 2),
    ROUND(MAX(avg_financial_stress) FILTER (WHERE profile = 'Low Churn Profile'), 2)
FROM profile_comparison;

-- 8.1 DEEP DIVE 1: HIGH-CHURN SEGMENT BY COMPLAINTS

SELECT
    complaints_count AS complaints,
    COUNT(*) AS customers,
    SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) AS churned,
    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS churn_rate
FROM bank_customers
WHERE utilization_ratio >= 0.30
  AND utilization_ratio <= 0.60
  AND customer_service_calls >= 3
GROUP BY complaints_count
ORDER BY complaints_count;

-- 8.2 DEEP DIVE 2: LOW-CHURN SEGMENT BY INCOME
-- Independently examines income levels within the selected low-churn profile.

SELECT
    CASE
        WHEN income <= 30000 THEN 'Up to 30K'
        WHEN income <= 60000 THEN '30K-60K'
        WHEN income <= 100000 THEN '60K-100K'
        WHEN income <= 150000 THEN '100K-150K'
        ELSE 'Above 150K'
    END AS income_bucket,

    COUNT(*) AS customers,

    SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END) AS churned,

    ROUND(
        100.0 * SUM(CASE WHEN churned = 1 THEN 1 ELSE 0 END)
        / COUNT(*),
        2
    ) AS churn_rate

FROM bank_customers

WHERE utilization_ratio < 0.30
  AND customer_service_calls = 0

GROUP BY income_bucket
ORDER BY income_bucket;



