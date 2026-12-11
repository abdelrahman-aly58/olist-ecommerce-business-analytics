
-- =========================================================
-- PROJECT: OLIST E-COMMERCE BUSINESS ANALYTICS
-- FILE: 03_sales_revenue_analysis
-- =========================================================
-- PURPOSE:
-- Analyze merchandise sales performance, monthly
-- trends, and the key drivers of sales growth.
--
-- DATASET: cyclistic-493813.olist_business
-- TABLES: orders, order_items
-- CURRENCY: BRL (Brazilian Real)
--
-- METHODOLOGY:
-- Analyze delivered orders using order-level sales.
-- Calculate merchandise value, AOV, freight costs,
-- monthly growth, and changes in order volume.
--
-- KEY FINDINGS:
-- Delivered orders: 96,478
-- Merchandise value: BRL 13,221,498.11
-- Average order value: BRL 137.04
-- Monthly analysis: January 2017 - August 2018
--
-- BUSINESS INSIGHT:
-- Sales changes reflect both order volume and AOV.
-- Order volume drove several early growth periods.
--
-- LIMITATIONS:
-- Merchandise value is not Olist's recognized revenue.
-- Recent months may have incomplete delivery outcomes.
-- =========================================================


-- =========================================================
-- SECTION 1: OVERALL SALES PERFORMANCE
-- =========================================================
-- Calculate total merchandise sales, AOV, and freight.
-- =========================================================

WITH delivered_order_sales AS (

    SELECT
        o.order_id,

        SUM(i.price) AS merchandise_value,

        SUM(i.freight_value) AS freight_value

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.order_items` AS i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY o.order_id

)

SELECT
    COUNT(*) AS delivered_orders,

    ROUND(
        SUM(merchandise_value), 2
    ) AS total_merchandise_value,

    ROUND(
        AVG(merchandise_value), 2
    ) AS average_order_value,

    ROUND(
        SUM(freight_value), 2
    ) AS total_freight_value,

    ROUND(
        SUM(merchandise_value + freight_value), 2
    ) AS total_order_value_including_freight

FROM delivered_order_sales;



-- =========================================================
-- SECTION 2: MONTHLY SALES PERFORMANCE
-- =========================================================
-- Analyze historical monthly sales, AOV, and growth.
-- Includes the full historical period.
-- =========================================================

WITH delivered_order_sales AS (

    SELECT
        o.order_id,

        DATE_TRUNC(
            DATE(o.order_purchase_timestamp),
            MONTH
        ) AS purchase_month,

        SUM(i.price) AS merchandise_value

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.order_items` AS i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp IS NOT NULL

    GROUP BY
        o.order_id,
        purchase_month

),

monthly_sales AS (

    SELECT
        purchase_month,

        COUNT(*) AS delivered_orders,

        ROUND(
            SUM(merchandise_value), 2
        ) AS total_merchandise_value,

        ROUND(
            AVG(merchandise_value), 2
        ) AS average_order_value

    FROM delivered_order_sales

    GROUP BY purchase_month

),

monthly_growth AS (

    SELECT
        *,

        LAG(total_merchandise_value) OVER (
            ORDER BY purchase_month
        ) AS previous_month_sales

    FROM monthly_sales

)

SELECT
    purchase_month,

    delivered_orders,

    total_merchandise_value,

    average_order_value,

    previous_month_sales,

    ROUND(
        SAFE_DIVIDE(
            total_merchandise_value - previous_month_sales,
            previous_month_sales
        ) * 100,
        2
    ) AS monthly_growth_pct

FROM monthly_growth

ORDER BY purchase_month;



-- =========================================================
-- SECTION 3: MONTHLY SALES RANKING
-- =========================================================
-- Rank months by merchandise sales from 2017 onward.
-- =========================================================

WITH delivered_order_sales AS (

    SELECT
        o.order_id,

        DATE_TRUNC(
            DATE(o.order_purchase_timestamp),
            MONTH
        ) AS purchase_month,

        SUM(i.price) AS merchandise_value

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.order_items` AS i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp IS NOT NULL

    GROUP BY
        o.order_id,
        purchase_month

),

monthly_sales AS (

    SELECT
        purchase_month,

        COUNT(*) AS delivered_orders,

        ROUND(
            SUM(merchandise_value), 2
        ) AS total_merchandise_value,

        ROUND(
            AVG(merchandise_value), 2
        ) AS average_order_value

    FROM delivered_order_sales

    WHERE purchase_month >= DATE '2017-01-01'

    GROUP BY purchase_month

),

monthly_growth AS (

    SELECT
        *,

        LAG(total_merchandise_value) OVER (
            ORDER BY purchase_month
        ) AS previous_month_sales

    FROM monthly_sales

)

SELECT
    purchase_month,

    delivered_orders,

    total_merchandise_value,

    average_order_value,

    previous_month_sales,

    ROUND(
        SAFE_DIVIDE(
            total_merchandise_value - previous_month_sales,
            previous_month_sales
        ) * 100,
        2
    ) AS monthly_growth_pct

FROM monthly_growth

ORDER BY total_merchandise_value DESC;



-- =========================================================
-- SECTION 4: MONTHLY SALES GROWTH DRIVERS
-- =========================================================
-- Compare sales, order volume, and AOV growth.
-- Reporting period: January 2017 onward.
-- =========================================================

WITH delivered_order_sales AS (

    SELECT
        o.order_id,

        DATE_TRUNC(
            DATE(o.order_purchase_timestamp),
            MONTH
        ) AS purchase_month,

        SUM(i.price) AS merchandise_value

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.order_items` AS i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp IS NOT NULL

    GROUP BY
        o.order_id,
        purchase_month

),

monthly_sales AS (

    SELECT
        purchase_month,

        COUNT(*) AS delivered_orders,

        SUM(merchandise_value)
            AS total_merchandise_value,

        AVG(merchandise_value)
            AS average_order_value

    FROM delivered_order_sales

    WHERE purchase_month >= DATE '2017-01-01'

    GROUP BY purchase_month

),

monthly_comparison AS (

    SELECT
        *,

        LAG(delivered_orders) OVER (
            ORDER BY purchase_month
        ) AS previous_month_orders,

        LAG(total_merchandise_value) OVER (
            ORDER BY purchase_month
        ) AS previous_month_sales,

        LAG(average_order_value) OVER (
            ORDER BY purchase_month
        ) AS previous_month_aov

    FROM monthly_sales

)

SELECT
    purchase_month,

    delivered_orders,

    ROUND(total_merchandise_value, 2)
        AS total_merchandise_value,

    ROUND(average_order_value, 2)
        AS average_order_value,

    ROUND(
        SAFE_DIVIDE(
            total_merchandise_value - previous_month_sales,
            previous_month_sales
        ) * 100,
        2
    ) AS sales_growth_pct,

    ROUND(
        SAFE_DIVIDE(
            delivered_orders - previous_month_orders,
            previous_month_orders
        ) * 100,
        2
    ) AS order_growth_pct,

    ROUND(
        SAFE_DIVIDE(
            average_order_value - previous_month_aov,
            previous_month_aov
        ) * 100,
        2
    ) AS aov_growth_pct

FROM monthly_comparison

ORDER BY purchase_month;



-- =========================================================
-- END OF SALES REVENUE ANALYSIS
-- =========================================================
