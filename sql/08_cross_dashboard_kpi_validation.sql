-- ============================================================================
-- PROJECT: OLIST BRAZILIAN E-COMMERCE BUSINESS ANALYTICS
-- FILE: 08_cross_dashboard_kpi_validation.sql
-- ============================================================================
-- PURPOSE:
-- Independently validate the key metrics used across four Tableau dashboards:
--   1. Executive Overview
--   2. Sales & Customers
--   3. Delivery & Customer Satisfaction
--   4. Payment Behavior
--
-- REPORTING PERIOD: January 1, 2017 - August 31, 2018 (inclusive)
-- SCOPE: Delivered orders only; purchase date determines reporting period.
-- CURRENCY: BRL (Brazilian real).
-- DATASET: `cyclistic-493813.olist_business`
--
-- QUERY EXECUTION:
-- Each of the seven sections is a self-contained BigQuery Standard SQL query.
-- Run individual sections by selecting their SQL, or run all seven statements.
-- The FINDINGS after each query are confirmed results from the project.
--
-- GENERAL DEFINITIONS:
-- Merchandise revenue: SUM(order_items.price), excluding freight.
-- Freight: SUM(order_items.freight_value).
-- Payment value: SUM(payments.payment_value), including amounts paid for
--                shipping; not interchangeable with merchandise revenue.
-- Unique customer: customer_unique_id (not customer_id).
-- Review: latest answered review per order from reviews_order_level.
-- Negative review: review_score IN (1, 2).
-- On time: delivered date <= estimated delivery date.
--
-- IMPORTANT LIMITATIONS:
-- 1. Findings apply to the selected delivered-order population, not to all
--    orders or the complete customer lifetime.
-- 2. Payment discrepancies are measured but their root causes are unknown.
-- 3. Observed associations do not establish causation.
-- 4. Monetary values reflect the dataset, not inflation-adjusted amounts.
-- ============================================================================


-- ============================================================================
-- SECTION 1: REVENUE AND PAYMENT RECONCILIATION
-- ============================================================================
-- PURPOSE:
-- Reconcile merchandise revenue, freight charges, and recorded payments.
-- Aggregate order items and payments separately at order level BEFORE
-- joining, to avoid many-to-many multiplication.
-- ============================================================================

WITH item_totals AS (
    SELECT
        order_id,
        SUM(price) AS merchandise_revenue,
        SUM(freight_value) AS freight_value
    FROM `cyclistic-493813.olist_business.order_items`
    GROUP BY order_id
),
payment_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS payment_value
    FROM `cyclistic-493813.olist_business.payments`
    GROUP BY order_id
),
order_reconciliation AS (
    SELECT
        o.order_id,
        COALESCE(i.merchandise_revenue, 0) AS merchandise_revenue,
        COALESCE(i.freight_value, 0) AS freight_value,
        COALESCE(p.payment_value, 0) AS payment_value
    FROM `cyclistic-493813.olist_business.orders` AS o
    LEFT JOIN item_totals AS i
        ON o.order_id = i.order_id
    LEFT JOIN payment_totals AS p
        ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
)
SELECT
    COUNT(*) AS delivered_orders,
    ROUND(SUM(merchandise_revenue), 2) AS merchandise_revenue_brl,
    ROUND(SUM(freight_value), 2) AS freight_value_brl,
    ROUND(SUM(merchandise_revenue + freight_value), 2)
        AS merchandise_plus_freight_brl,
    ROUND(SUM(payment_value), 2) AS total_payment_value_brl,
    ROUND(SUM(payment_value - merchandise_revenue - freight_value), 2)
        AS payment_difference_brl,
    COUNTIF(ABS(payment_value - merchandise_revenue - freight_value) > 0.01)
        AS orders_with_payment_difference
FROM order_reconciliation;

-- SECTION 1: VALIDATED FINDINGS
-- Delivered orders:                       96,211
-- Merchandise revenue:              R$13,181,027.13
-- Freight value:                     R$2,192,092.88
-- Merchandise + freight:            R$15,373,120.01
-- Total payment value:              R$15,375,875.44
-- Net payment difference:               +R$2,755.43
-- Orders with a difference > R$0.01:           294 (about 0.31%)
--
-- BUSINESS INSIGHT:
-- Freight explains almost all of the difference between merchandise revenue
-- and payments. The remaining net difference is about 0.018% of payments.
--
-- LIMITATION:
-- The net difference may conceal positive and negative order-level offsets.
-- Do not replace either reported metric or assume the discrepancy is fraud.


-- ============================================================================
-- SECTION 2: PAYMENT DISCREPANCY INVESTIGATION
-- ============================================================================
-- PURPOSE:
-- Classify above-expected, below-expected, and matching order payments.
-- Detect orders missing payment or order-item records.
-- TOLERANCE: differences > R$0.01 or < -R$0.01 are exceptions.
-- ============================================================================

WITH item_totals AS (
    SELECT
        order_id,
        SUM(price) AS merchandise_revenue,
        SUM(freight_value) AS freight_value
    FROM `cyclistic-493813.olist_business.order_items`
    GROUP BY order_id
),
payment_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS payment_value
    FROM `cyclistic-493813.olist_business.payments`
    GROUP BY order_id
),
order_reconciliation AS (
    SELECT
        o.order_id,
        ROUND(
            COALESCE(p.payment_value, 0)
            - COALESCE(i.merchandise_revenue, 0)
            - COALESCE(i.freight_value, 0),
            2
        ) AS payment_difference_brl,
        i.order_id IS NULL AS missing_order_items,
        p.order_id IS NULL AS missing_payment
    FROM `cyclistic-493813.olist_business.orders` AS o
    LEFT JOIN item_totals AS i
        ON o.order_id = i.order_id
    LEFT JOIN payment_totals AS p
        ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
),
classified_orders AS (
    SELECT
        *,
        CASE
            WHEN payment_difference_brl > 0.01 THEN 'Payment Above Expected'
            WHEN payment_difference_brl < -0.01 THEN 'Payment Below Expected'
            ELSE 'Matched Within Tolerance'
        END AS discrepancy_status
    FROM order_reconciliation
)
SELECT
    discrepancy_status,
    COUNT(*) AS total_orders,
    ROUND(SUM(payment_difference_brl), 2) AS net_difference_brl,
    ROUND(SUM(ABS(payment_difference_brl)), 2) AS absolute_difference_brl,
    ROUND(MAX(ABS(payment_difference_brl)), 2)
        AS largest_order_difference_brl,
    COUNTIF(missing_order_items) AS orders_missing_items,
    COUNTIF(missing_payment) AS orders_missing_payments
FROM classified_orders
GROUP BY discrepancy_status
ORDER BY discrepancy_status;

-- SECTION 2: VALIDATED FINDINGS
-- Matched within tolerance:           95,917 orders
--   Net difference:                       -R$0.66
--   Sum of absolute differences:           R$2.70
-- Payment above expected:               257 orders
--   Total positive differences:       +R$2,889.79
--   Largest difference:                 R$182.81
-- Payment below expected:                37 orders
--   Total negative differences:         -R$133.70
--   Largest absolute difference:         R$21.80
-- Total materially discrepant:           294 orders
-- Total net difference:                +R$2,755.43
-- Missing payment records:                 0 orders
-- Missing order-item records:              0 orders
--
-- BUSINESS INSIGHT:
-- 95,917 of 96,211 delivered orders match within R$0.01.
-- Above-expected payments are more frequent than below-expected payments.
--
-- LIMITATIONS:
-- The underlying cause of mismatches is unverified. The net difference is
-- smaller than the aggregate absolute difference because amounts offset.
-- The classification follows the ROUND(..., 2) and tolerance in this query.


-- ============================================================================
-- SECTION 3: SALES AND CUSTOMER KPI VALIDATION
-- ============================================================================
-- PURPOSE:
-- Verify the Executive Overview and Sales & Customers dashboard KPIs.
-- Customer identity uses customer_unique_id. Count orders only after
-- reducing order items to one row per order.
-- ============================================================================

WITH eligible_orders AS (
    SELECT
        order_id,
        customer_id
    FROM `cyclistic-493813.olist_business.orders`
    WHERE order_status = 'delivered'
      AND DATE(order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
),
item_totals AS (
    SELECT
        oi.order_id,
        SUM(oi.price) AS merchandise_revenue,
        SUM(oi.freight_value) AS freight_value
    FROM `cyclistic-493813.olist_business.order_items` AS oi
    INNER JOIN eligible_orders AS o
        ON oi.order_id = o.order_id
    GROUP BY oi.order_id
),
order_level AS (
    SELECT
        o.order_id,
        c.customer_unique_id,
        COALESCE(i.merchandise_revenue, 0) AS merchandise_revenue,
        COALESCE(i.freight_value, 0) AS freight_value
    FROM eligible_orders AS o
    INNER JOIN `cyclistic-493813.olist_business.customers` AS c
        ON o.customer_id = c.customer_id
    LEFT JOIN item_totals AS i
        ON o.order_id = i.order_id
)
SELECT
    COUNT(*) AS delivered_orders,
    COUNT(DISTINCT customer_unique_id) AS unique_customers,
    ROUND(SUM(merchandise_revenue), 2) AS merchandise_revenue_brl,
    ROUND(SAFE_DIVIDE(SUM(merchandise_revenue), COUNT(*)), 2)
        AS average_order_value_brl,
    ROUND(SUM(freight_value), 2) AS freight_value_brl,
    ROUND(SUM(merchandise_revenue + freight_value), 2)
        AS total_value_including_freight_brl
FROM order_level;

-- SECTION 3: VALIDATED FINDINGS
-- Delivered orders:                       96,211
-- Unique customers:                      93,104
-- Merchandise revenue:              R$13,181,027.13
-- Average order value (merchandise):     R$137.00
-- Freight value:                     R$2,192,092.88
-- Merchandise + freight:            R$15,373,120.01
--
-- VALIDATION RESULT:
-- All six KPIs match the corresponding Tableau reporting figures.
--
-- BUSINESS INSIGHT:
-- AOV measures product value per delivered order; it is not the total
-- amount paid per order (which can include freight and adjustments).
--
-- LIMITATION:
-- This does not include orders outside the reporting period or orders
-- that were not delivered.


-- ============================================================================
-- SECTION 4: DELIVERY AND SATISFACTION KPI VALIDATION
-- ============================================================================
-- PURPOSE:
-- Independently validate delivery and review metrics for Dashboard 3.
-- Latest answered review per order is already selected in reviews_order_level.
-- Exclude missing dates from on-time and late delivery denominators.
-- ============================================================================

WITH order_level AS (
    SELECT
        o.order_id,
        DATE(o.order_purchase_timestamp) AS purchase_date,
        DATE(o.order_delivered_customer_date) AS delivered_date,
        DATE(o.order_estimated_delivery_date) AS estimated_delivery_date,
        r.review_score
    FROM `cyclistic-493813.olist_business.orders` AS o
    LEFT JOIN `cyclistic-493813.olist_business.reviews_order_level` AS r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
)
SELECT
    COUNT(*) AS delivered_orders,
    COUNTIF(review_score IS NOT NULL) AS reviewed_orders,
    COUNTIF(review_score IS NULL) AS orders_without_reviews,
    COUNTIF(
        delivered_date IS NOT NULL
        AND estimated_delivery_date IS NOT NULL
    ) AS orders_with_comparable_delivery_dates,
    ROUND(
        SAFE_DIVIDE(
            COUNTIF(
                delivered_date IS NOT NULL
                AND estimated_delivery_date IS NOT NULL
                AND delivered_date <= estimated_delivery_date
            ),
            COUNTIF(
                delivered_date IS NOT NULL
                AND estimated_delivery_date IS NOT NULL
            )
        ) * 100,
        2
    ) AS on_time_delivery_rate_pct,
    ROUND(AVG(DATE_DIFF(delivered_date, purchase_date, DAY)), 2)
        AS average_delivery_days,
    ROUND(AVG(review_score), 2) AS average_review_score,
    ROUND(
        SAFE_DIVIDE(
            COUNTIF(
                review_score IN (1, 2)
                AND delivered_date > estimated_delivery_date
            ),
            COUNTIF(
                review_score IS NOT NULL
                AND delivered_date > estimated_delivery_date
            )
        ) * 100,
        2
    ) AS negative_review_rate_late_pct,
    ROUND(
        SAFE_DIVIDE(
            COUNTIF(
                review_score IN (1, 2)
                AND delivered_date <= estimated_delivery_date
            ),
            COUNTIF(
                review_score IS NOT NULL
                AND delivered_date IS NOT NULL
                AND estimated_delivery_date IS NOT NULL
                AND delivered_date <= estimated_delivery_date
            )
        ) * 100,
        2
    ) AS negative_review_rate_on_time_pct
FROM order_level;

-- SECTION 4: VALIDATED FINDINGS
-- Delivered orders:                       96,211
-- Reviewed orders:                        95,568
-- Orders without reviews:                   643
-- Orders with comparable delivery dates: 96,203
-- On-time delivery rate:                  93.21%
-- Average delivery time:                 12.48 days
-- Average review score:                   4.16 / 5
-- Negative review rate, late orders:      62.42%
-- Negative review rate, on-time orders:    9.25%
--
-- VALIDATION RESULT:
-- The five main delivery/satisfaction KPI values match Tableau Dashboard 3.
--
-- BUSINESS INSIGHT:
-- The negative review rate among late orders is approximately 6.75 times
-- the rate among on-time orders (62.42 / 9.25).
--
-- LIMITATIONS:
-- This is an observational association, not evidence of causality.
-- Orders without reviews are excluded from review-score/rate denominators.
-- Records missing comparable delivery dates are excluded from timing rates.


-- ============================================================================
-- SECTION 5: PAYMENT BEHAVIOR KPI VALIDATION
-- ============================================================================
-- PURPOSE:
-- Independently verify payment value, credit-card share, and installment
-- averages using unaggregated payment records (not the Tableau export).
-- ============================================================================

WITH eligible_payments AS (
    SELECT
        p.order_id,
        p.payment_type,
        p.payment_installments,
        p.payment_value
    FROM `cyclistic-493813.olist_business.payments` AS p
    INNER JOIN `cyclistic-493813.olist_business.orders` AS o
        ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
)
SELECT
    COUNT(*) AS total_payment_records,
    COUNT(DISTINCT order_id) AS unique_orders_with_payments,
    ROUND(SUM(payment_value), 2) AS total_payment_value_brl,
    ROUND(
        SUM(IF(payment_type = 'credit_card', payment_value, 0)),
        2
    ) AS credit_card_payment_value_brl,
    ROUND(
        SAFE_DIVIDE(
            SUM(IF(payment_type = 'credit_card', payment_value, 0)),
            SUM(payment_value)
        ) * 100,
        2
    ) AS credit_card_payment_share_pct,
    COUNTIF(
        payment_type = 'credit_card'
        AND payment_installments >= 1
    ) AS credit_card_payment_records,
    ROUND(
        AVG(
            IF(
                payment_type = 'credit_card'
                AND payment_installments >= 1,
                payment_installments,
                NULL
            )
        ),
        2
    ) AS average_credit_card_installments
FROM eligible_payments;

-- SECTION 5: VALIDATED FINDINGS
-- Total payment records:                 100,473
-- Unique orders with payments:            96,211
-- Total payment value:              R$15,375,875.44
-- Credit card payment value:        R$12,063,100.59
-- Credit card share of payment value:     78.45%
-- Credit card records with >= 1 installment: 74,374
-- Average credit card installments:        3.50
--
-- VALIDATION RESULT:
-- All three headline Tableau payment KPIs match the raw-payment query.
-- The Tableau weighted average equals the original-record AVG result.
--
-- BUSINESS INSIGHT:
-- Credit cards represent 78.45% of recorded payment value.
--
-- LIMITATIONS:
-- An order can have multiple payment records and/or payment methods.
-- Share is by payment VALUE, not by orders or customers.
-- The installment average is across eligible credit-card payment RECORDS.


-- ============================================================================
-- SECTION 6: CUSTOMER REPEAT PURCHASE VALIDATION
-- ============================================================================
-- PURPOSE:
-- Verify the observed repeat purchase rate in Dashboard 2 using distinct
-- delivered orders per customer_unique_id during the reporting period.
-- ============================================================================

WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM `cyclistic-493813.olist_business.orders` AS o
    INNER JOIN `cyclistic-493813.olist_business.customers` AS c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_unique_customers,
    COUNTIF(total_orders = 1) AS one_time_customers,
    COUNTIF(total_orders > 1) AS repeat_customers,
    ROUND(
        SAFE_DIVIDE(COUNTIF(total_orders > 1), COUNT(*)) * 100,
        2
    ) AS repeat_purchase_rate_pct,
    MAX(total_orders) AS maximum_orders_per_customer
FROM customer_orders;

-- SECTION 6: VALIDATED FINDINGS
-- Unique customers:                      93,104
-- One-time customers:                    90,315
-- Repeat customers:                       2,789
-- Repeat purchase rate:                   3.00%
-- Maximum delivered orders per customer:     15
--
-- VALIDATION RESULT:
-- 3.00% matches Tableau Dashboard 2 (Sales & Customers).
--
-- BUSINESS INSIGHT:
-- Repeat purchasing was uncommon among the observed customer population.
--
-- LIMITATIONS:
-- This is an in-window repeat purchase rate, not a cohort retention rate
-- or lifetime customer value/loyalty measure. Recent customers have less
-- follow-up time to make a second purchase.


-- ============================================================================
-- SECTION 7: PRODUCT CATEGORY REVENUE VALIDATION
-- ============================================================================
-- PURPOSE:
-- Verify that product-category revenue reconciles with total merchandise
-- revenue, and that the category rankings match Dashboard 2.
-- LEFT JOIN preserves order items with missing product/category metadata.
-- ============================================================================

WITH category_sales AS (
    SELECT
        COALESCE(
            t.product_category_name_english,
            'Uncategorized'
        ) AS category_name,
        oi.order_id,
        oi.order_item_id,
        oi.price
    FROM `cyclistic-493813.olist_business.order_items` AS oi
    INNER JOIN `cyclistic-493813.olist_business.orders` AS o
        ON oi.order_id = o.order_id
    LEFT JOIN `cyclistic-493813.olist_business.products` AS p
        ON oi.product_id = p.product_id
    LEFT JOIN `cyclistic-493813.olist_business.category_translation` AS t
        ON p.product_category_name = t.product_category_name
    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
),
category_summary AS (
    SELECT
        category_name,
        COUNT(*) AS order_item_records,
        ROUND(SUM(price), 2) AS merchandise_revenue_brl
    FROM category_sales
    GROUP BY category_name
)
SELECT
    ROW_NUMBER() OVER (
        ORDER BY merchandise_revenue_brl DESC, category_name
    ) AS revenue_rank,
    category_name,
    order_item_records,
    merchandise_revenue_brl,
    ROUND(
        SAFE_DIVIDE(
            merchandise_revenue_brl,
            SUM(merchandise_revenue_brl) OVER ()
        ) * 100,
        2
    ) AS revenue_share_pct,
    ROUND(SUM(merchandise_revenue_brl) OVER (), 2)
        AS total_category_revenue_brl
FROM category_summary
ORDER BY revenue_rank;

-- SECTION 7: VALIDATED FINDINGS
-- Category groups returned:                 74
-- Total merchandise revenue:       R$13,181,027.13
--
-- TOP FIVE CATEGORIES BY MERCHANDISE REVENUE:
-- Rank  Category                Revenue (BRL)       Share
-- 1     health_beauty           R$1,229,557.50       9.33%
-- 2     watches_gifts           R$1,163,465.91       8.83%
-- 3     bed_bath_table          R$1,022,955.77       7.76%
-- 4     sports_leisure            R$952,840.40       7.23%
-- 5     computers_accessories     R$888,055.59       6.74%
--
-- Top five combined revenue:        R$5,256,875.17
-- Top five share of revenue:              39.88%
--
-- VALIDATION RESULT:
-- Total category revenue matches overall merchandise revenue, and
-- the top five rankings match Tableau Dashboard 2.
--
-- BUSINESS INSIGHT:
-- Approximately 40% of merchandise revenue comes from five categories,
-- so product-category concentration is meaningful for commercial analysis.
--
-- LIMITATIONS:
-- Merchandise revenue excludes freight.
-- Items with missing/unmapped category names are labeled 'Uncategorized'.
-- Ranks and category shares apply only to delivered orders in this period.


-- ============================================================================
-- FINAL PROJECT VALIDATION SUMMARY
-- ============================================================================
-- SECTION 1: PASS - Revenue, freight, and payment totals reconciled;
--                   R$2,755.43 net outstanding payment difference documented.
-- SECTION 2: PASS - 294 discrepant orders identified and classified;
--                   no missing payment or item records.
-- SECTION 3: PASS - Sales and customer KPIs match Tableau.
-- SECTION 4: PASS - Delivery and satisfaction KPIs match Tableau.
-- SECTION 5: PASS - Payment behavior KPIs match Tableau.
-- SECTION 6: PASS - Repeat purchase rate (3.00%) matches Tableau.
-- SECTION 7: PASS - Product-category revenue and top rankings match Tableau.
--
-- PORTFOLIO-READY CONCLUSIONS:
-- * Merchandise revenue: R$13.18M across 96,211 delivered orders.
-- * Recorded customer payments: R$15.38M, primarily including freight.
-- * Credit cards: 78.45% of recorded payment value.
-- * Observed repeat purchase rate: 3.00%.
-- * On-time delivery rate: 93.21%; average delivery: 12.48 days.
-- * Late deliveries have a 62.42% negative review rate vs 9.25% on time.
-- * Top five product categories contribute about 39.88% of revenue.
--
-- FINAL LIMITATION:
-- 'PASS' means the documented metrics reconcile with the Tableau results
-- or are internally consistent. It does not imply that the source dataset
-- is free from errors, nor explain the remaining payment discrepancies.
-- ============================================================================
