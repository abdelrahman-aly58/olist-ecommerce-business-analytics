
-- =====================================================
-- PROJECT: OLIST E-COMMERCE BUSINESS ANALYTICS
-- FILE: 05_delivery_performance_analysis
-- =====================================================
-- PURPOSE:
-- Analyze delivery times, on-time delivery rates,
-- potential delivery delays, and the relationship
-- between geographic distance and delivery performance.
--
-- DATASET: cyclistic-493813.olist_business
--
-- TABLES:
-- orders
-- order_items
-- customers
-- sellers
-- geolocation_cleaned
-- =====================================================


-- =====================================================
-- SECTION 1: OVERALL DELIVERY PERFORMANCE
-- =====================================================
-- PURPOSE:
-- Calculate average delivery time, late deliveries,
-- and on-time delivery percentage.
-- =====================================================

WITH delivered_orders AS (

    SELECT
        order_id,

        DATE(order_purchase_timestamp)
            AS purchase_date,

        DATE(order_delivered_customer_date)
            AS delivery_date,

        DATE(order_estimated_delivery_date)
            AS estimated_delivery_date

    FROM `cyclistic-493813.olist_business.orders`

    WHERE order_status = 'delivered'

)

SELECT
    COUNT(*) AS delivered_orders,

    COUNTIF(delivery_date IS NULL)
        AS missing_delivery_dates,

    COUNTIF(estimated_delivery_date IS NULL)
        AS missing_estimated_dates,

    COUNTIF(delivery_date < purchase_date)
        AS invalid_delivery_dates,

    ROUND(
        AVG(
            IF(
                delivery_date >= purchase_date,
                DATE_DIFF(
                    delivery_date,
                    purchase_date,
                    DAY
                ),
                NULL
            )
        ),
        2
    ) AS average_delivery_days,

    COUNTIF(
        delivery_date <= estimated_delivery_date
    ) AS on_time_deliveries,

    COUNTIF(
        delivery_date > estimated_delivery_date
    ) AS late_deliveries,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(
                delivery_date <= estimated_delivery_date
            ),
            COUNTIF(
                delivery_date IS NOT NULL
                AND estimated_delivery_date IS NOT NULL
            )
        ) * 100,
        2
    ) AS on_time_delivery_pct

FROM delivered_orders;




-- =====================================================
-- SECTION 2: MONTHLY DELIVERY PERFORMANCE
-- =====================================================
-- PURPOSE:
-- Track average delivery time and on-time delivery
-- rates from January 2017 through August 2018.
-- =====================================================

WITH delivery_records AS (

    SELECT
        DATE_TRUNC(
            DATE(order_purchase_timestamp),
            MONTH
        ) AS purchase_month,

        DATE(order_purchase_timestamp)
            AS purchase_date,

        DATE(order_delivered_customer_date)
            AS delivery_date,

        DATE(order_estimated_delivery_date)
            AS estimated_delivery_date

    FROM `cyclistic-493813.olist_business.orders`

    WHERE order_status = 'delivered'
      AND DATE(order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'

),

monthly_performance AS (

    SELECT
        purchase_month,

        COUNT(*) AS delivered_orders,

        ROUND(
            AVG(
                IF(
                    delivery_date >= purchase_date,
                    DATE_DIFF(
                        delivery_date,
                        purchase_date,
                        DAY
                    ),
                    NULL
                )
            ),
            2
        ) AS average_delivery_days,

        COUNTIF(
            delivery_date <= estimated_delivery_date
        ) AS on_time_deliveries,

        COUNTIF(
            delivery_date > estimated_delivery_date
        ) AS late_deliveries

    FROM delivery_records

    GROUP BY purchase_month

)

SELECT
    purchase_month,

    delivered_orders,

    average_delivery_days,

    on_time_deliveries,

    late_deliveries,

    ROUND(
        SAFE_DIVIDE(
            on_time_deliveries,
            on_time_deliveries + late_deliveries
        ) * 100,
        2
    ) AS on_time_delivery_pct

FROM monthly_performance

ORDER BY purchase_month;




-- =====================================================
-- SECTION 3: DELIVERY PERFORMANCE BY DISTANCE
-- =====================================================
-- PURPOSE:
-- Examine the relationship between geographic distance
-- and delivery performance.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHOD:
-- Analyze single-seller delivered orders with valid
-- customer and seller geographic coordinates.
--
-- FINDINGS:
-- Total orders analyzed: 94,460.
--
-- Under 100 km:
-- Average delivery time: 6.43 days.
--
-- 100-499 km:
-- Average delivery time: 11.48 days.
--
-- 500-999 km:
-- Average delivery time: 14.29 days.
--
-- 1000+ km:
-- Average delivery time: 19.11 days.
--
-- BUSINESS INSIGHT:
-- Longer geographic distances are associated with
-- longer delivery times and more delivery delays.
-- Further analysis is needed to identify the
-- operational causes of these delays.
--
-- LIMITATIONS:
-- Distance represents approximate straight-line
-- distance, not actual transportation distance.
-- Multi-seller orders are excluded.
-- =====================================================

WITH single_seller_orders AS (

    SELECT
        i.order_id,
        MIN(i.seller_id) AS seller_id

    FROM `cyclistic-493813.olist_business.order_items` AS i

    GROUP BY i.order_id

    HAVING COUNT(DISTINCT i.seller_id) = 1

),

order_distances AS (

    SELECT
        o.order_id,

        DATE(o.order_purchase_timestamp)
            AS purchase_date,

        DATE(o.order_delivered_customer_date)
            AS delivery_date,

        DATE(o.order_estimated_delivery_date)
            AS estimated_delivery_date,

        ST_DISTANCE(
            ST_GEOGPOINT(sg.longitude, sg.latitude),
            ST_GEOGPOINT(cg.longitude, cg.latitude)
        ) / 1000 AS distance_km

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN single_seller_orders AS os
        ON o.order_id = os.order_id

    INNER JOIN `cyclistic-493813.olist_business.customers` AS c
        ON o.customer_id = c.customer_id

    INNER JOIN `cyclistic-493813.olist_business.sellers` AS s
        ON os.seller_id = s.seller_id

    INNER JOIN `cyclistic-493813.olist_business.geolocation_cleaned` AS cg
        ON c.customer_zip_code_prefix = cg.zip_code_prefix

    INNER JOIN `cyclistic-493813.olist_business.geolocation_cleaned` AS sg
        ON s.seller_zip_code_prefix = sg.zip_code_prefix

    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL

),

distance_groups AS (

    SELECT
        *,

        CASE
            WHEN distance_km < 100 THEN 'Under 100 km'
            WHEN distance_km < 500 THEN '100-499 km'
            WHEN distance_km < 1000 THEN '500-999 km'
            ELSE '1000+ km'
        END AS distance_group,

        CASE
            WHEN distance_km < 100 THEN 1
            WHEN distance_km < 500 THEN 2
            WHEN distance_km < 1000 THEN 3
            ELSE 4
        END AS sort_order

    FROM order_distances

)

SELECT
    distance_group,

    COUNT(*) AS delivered_orders,

    ROUND(AVG(distance_km), 2)
        AS average_distance_km,

    ROUND(
        AVG(
            DATE_DIFF(delivery_date, purchase_date, DAY)
        ),
        2
    ) AS average_delivery_days,

    COUNTIF(delivery_date <= estimated_delivery_date)
        AS on_time_deliveries,

    COUNTIF(delivery_date > estimated_delivery_date)
        AS late_deliveries

FROM distance_groups

GROUP BY distance_group, sort_order

ORDER BY sort_order;




-- =====================================================
-- SECTION 4: DELIVERY PERFORMANCE BY STATE
-- =====================================================
-- PURPOSE:
-- Identify states with poor delivery performance
-- and high volumes of late deliveries.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHOD:
-- Analyze delivered orders by customer state.
-- Exclude missing delivery and estimated dates.
--
-- KEY FINDINGS:
-- AL: Highest late-delivery rate (21.46%).
-- MA: Second-highest late-delivery rate (17.53%).
-- RJ: 1,495 late orders; 12.14% late-delivery rate.
-- SP: 1,817 late orders; 4.50% late-delivery rate.
--
-- RJ and SP account for 50.71% of all late orders.
--
-- BUSINESS INSIGHT:
-- RJ is a priority for further investigation because
-- its late-delivery rate is much higher than SP's,
-- while also contributing many late orders.
--
-- NOTE:
-- State-level results show where delivery problems
-- occur, not necessarily their underlying causes.
-- =====================================================

WITH state_delivery_records AS (

    SELECT
        o.order_id,

        c.customer_state AS destination_state,

        DATE(o.order_purchase_timestamp)
            AS purchase_date,

        DATE(o.order_delivered_customer_date)
            AS delivery_date,

        DATE(o.order_estimated_delivery_date)
            AS estimated_delivery_date

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.customers` AS c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL

),

state_performance AS (

    SELECT
        destination_state,

        COUNT(*) AS delivered_orders,

        ROUND(
            AVG(
                DATE_DIFF(
                    delivery_date,
                    purchase_date,
                    DAY
                )
            ),
            2
        ) AS average_delivery_days,

        COUNTIF(
            delivery_date <= estimated_delivery_date
        ) AS on_time_deliveries,

        COUNTIF(
            delivery_date > estimated_delivery_date
        ) AS late_deliveries,

        ROUND(
            AVG(
                IF(
                    delivery_date > estimated_delivery_date,
                    DATE_DIFF(
                        delivery_date,
                        estimated_delivery_date,
                        DAY
                    ),
                    NULL
                )
            ),
            2
        ) AS average_days_late

    FROM state_delivery_records

    GROUP BY destination_state

)

SELECT
    destination_state,

    delivered_orders,

    average_delivery_days,

    on_time_deliveries,

    late_deliveries,

    ROUND(
        SAFE_DIVIDE(
            on_time_deliveries,
            delivered_orders
        ) * 100,
        2
    ) AS on_time_delivery_pct,

    ROUND(
        SAFE_DIVIDE(
            late_deliveries,
            delivered_orders
        ) * 100,
        2
    ) AS late_delivery_pct,

    average_days_late,

    ROUND(
        SAFE_DIVIDE(
            late_deliveries,
            SUM(late_deliveries) OVER ()
        ) * 100,
        2
    ) AS share_of_total_late_orders_pct

FROM state_performance

ORDER BY late_delivery_pct DESC;
