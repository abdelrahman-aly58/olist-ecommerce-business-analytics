
-- =========================================================
-- PROJECT: OLIST E-COMMERCE BUSINESS ANALYTICS
-- FILE: 02_customer_repeat_purchase_analysis
-- PURPOSE: Analyze customer purchasing behavior and
--          measure the customer repeat purchase rate.
--
-- DATASET: cyclistic-493813.olist_business
-- TABLES: customers, orders
-- =========================================================


-- =========================================================
-- 1. CUSTOMER REPEAT PURCHASE ANALYSIS
-- =========================================================
-- PURPOSE:
-- Identify one-time and repeat customers to understand
-- customer purchasing behavior.
--
-- METHODOLOGY:
-- Use customer_unique_id to identify individual customers.
-- Count distinct delivered orders for each customer.
-- Classify customers as:
--   One-time: Exactly 1 delivered order.
--   Repeat: More than 1 delivered order.
-- Calculate repeat purchase rate as the percentage
-- of customers who placed multiple delivered orders.
--
-- FINDINGS:
-- Total customers: 93,358
-- One-time customers: 90,557
-- Repeat customers: 2,801
-- Repeat purchase rate: 3.00%
--
-- BUSINESS INSIGHT:
-- Most customers made only one delivered purchase
-- during the observed period.
-- The low repeat purchase rate suggests an opportunity
-- to investigate customer retention and repurchasing.
--
-- LIMITATION:
-- This analysis does not account for differences
-- in customer observation periods or purchase timing.
-- =========================================================

WITH customer_orders AS (

    SELECT
        c.customer_unique_id,

        COUNT(DISTINCT o.order_id) AS total_purchases

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.customers` AS c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_unique_id

)

SELECT
    COUNT(*) AS total_customers,

    COUNTIF(total_purchases = 1) AS one_time_customers,

    COUNTIF(total_purchases > 1) AS repeat_customers,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(total_purchases > 1),
            COUNT(*)
        ) * 100,
        2
    ) AS repeat_purchase_rate

FROM customer_orders;


-- =========================================================
-- END OF CUSTOMER REPEAT PURCHASE ANALYSIS
-- =========================================================
