
-- =====================================================
-- PROJECT: OLIST E-COMMERCE BUSINESS ANALYTICS
-- FILE: 06_customer_reviews_and_satisfaction_analysis
-- =====================================================
-- PURPOSE:
-- Analyze customer satisfaction, review scores,
-- negative feedback, and the relationship between
-- delivery performance and customer ratings.
--
-- DATASET: cyclistic-493813.olist_business
--
-- TABLES:
-- orders
-- reviews_order_level
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHODOLOGY:
-- Use the latest answered review per order.
-- Focus on delivered orders.
-- =====================================================


-- =====================================================
-- SECTION 1: OVERALL CUSTOMER SATISFACTION
-- =====================================================
-- PURPOSE:
-- Measure customer satisfaction among delivered orders.
-- Calculate review coverage, average review score,
-- negative review rate, and positive review rate.
--
-- REVIEW CLASSIFICATION:
-- Negative: 1-2 stars.
-- Neutral: 3 stars.
-- Positive: 4-5 stars.
--
-- FINDINGS:
-- Delivered orders: 96,211.
-- Reviewed orders: 95,568.
-- Orders without reviews: 643.
-- Review coverage: 99.33%.
-- Average review score: 4.16 / 5.
-- Negative reviews: 12,229 (12.80%).
-- Neutral reviews: 7,895 (8.26%).
-- Positive reviews: 75,444 (78.94%).
--
-- BUSINESS INSIGHT:
-- Customer satisfaction is generally positive, with
-- 78.94% of reviewed orders receiving 4-5 stars.
-- However, 12.80% received negative ratings.
-- Further analysis will examine whether delivery
-- delays are associated with customer dissatisfaction.
--
-- LIMITATIONS:
-- Review percentages are calculated using reviewed
-- delivered orders, excluding missing review scores.
-- The latest answered review is used to represent
-- satisfaction for orders with multiple reviews.
-- Reviews reflect reported customer satisfaction
-- and do not establish the causes of dissatisfaction.
-- =====================================================

WITH delivered_order_reviews AS (

    SELECT
        o.order_id,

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

    COUNTIF(review_score IS NOT NULL)
        AS reviewed_orders,

    COUNTIF(review_score IS NULL)
        AS orders_without_reviews,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(review_score IS NOT NULL),
            COUNT(*)
        ) * 100,
        2
    ) AS review_coverage_pct,

    ROUND(
        AVG(review_score),
        2
    ) AS average_review_score,

    COUNTIF(review_score BETWEEN 1 AND 2)
        AS negative_reviews,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(review_score BETWEEN 1 AND 2),
            COUNTIF(review_score IS NOT NULL)
        ) * 100,
        2
    ) AS negative_review_pct,

    COUNTIF(review_score = 3)
        AS neutral_reviews,

    COUNTIF(review_score BETWEEN 4 AND 5)
        AS positive_reviews,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(review_score BETWEEN 4 AND 5),
            COUNTIF(review_score IS NOT NULL)
        ) * 100,
        2
    ) AS positive_review_pct

FROM delivered_order_reviews;




-- =====================================================
-- SECTION 2: REVIEW SCORE DISTRIBUTION
-- =====================================================
-- PURPOSE:
-- Analyze the distribution of customer review scores
-- from 1 to 5 stars and identify the most common ratings.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHOD:
-- Use the latest answered review per order.
-- Include only delivered orders with review scores.
-- Calculate the percentage of reviewed orders
-- receiving each rating.
--
-- FINDINGS:
-- Total reviewed delivered orders: 95,568.
-- 1-star reviews: 9,314 (9.75%).
-- 2-star reviews: 2,915 (3.05%).
-- 3-star reviews: 7,895 (8.26%).
-- 4-star reviews: 18,837 (19.71%).
-- 5-star reviews: 56,607 (59.23%).
--
-- BUSINESS INSIGHT:
-- Five-star reviews account for the majority of
-- customer ratings (59.23%), indicating generally
-- positive customer satisfaction.
--
-- However, 1-star reviews represent approximately
-- 76.2% of negative reviews (1-2 stars), suggesting
-- that reported dissatisfaction is frequently severe.
--
-- VALIDATION:
-- The total number of reviewed orders is 95,568.
-- Negative reviews: 12,229.
-- Neutral reviews: 7,895.
-- Positive reviews: 75,444.
-- Results reconcile with Section 1.
--
-- LIMITATIONS:
-- Only delivered orders with available review scores
-- are included in this analysis.
-- Review scores represent customer-reported satisfaction
-- and do not identify the underlying causes of feedback.
-- =====================================================

SELECT
    r.review_score,

    COUNT(*) AS reviewed_orders,

    ROUND(
        SAFE_DIVIDE(
            COUNT(*),
            SUM(COUNT(*)) OVER ()
        ) * 100,
        2
    ) AS percentage_of_reviews

FROM `cyclistic-493813.olist_business.orders` AS o

INNER JOIN `cyclistic-493813.olist_business.reviews_order_level` AS r
    ON o.order_id = r.order_id

WHERE o.order_status = 'delivered'
  AND DATE(o.order_purchase_timestamp)
      BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'

GROUP BY r.review_score

ORDER BY r.review_score;




-- =====================================================
-- SECTION 3: DELIVERY PERFORMANCE VS CUSTOMER SATISFACTION
-- =====================================================
-- PURPOSE:
-- Investigate the relationship between delivery
-- performance and customer satisfaction.
-- Compare average review scores and negative review
-- rates between on-time and late deliveries.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHOD:
-- Use the latest answered review per order.
-- Include delivered orders with valid delivery dates,
-- estimated delivery dates, and review scores.
-- Classify deliveries using calendar dates.
--
-- FINDINGS:
-- Total reviewed orders analyzed: 95,560.
--
-- ON-TIME DELIVERIES:
-- Reviewed orders: 89,182.
-- Average review score: 4.29 / 5.
-- Negative reviews: 8,247 (9.25%).
-- Positive reviews: 73,734 (82.68%).
--
-- LATE DELIVERIES:
-- Reviewed orders: 6,378.
-- Average review score: 2.27 / 5.
-- Negative reviews: 3,981 (62.42%).
-- Positive reviews: 1,703 (26.70%).
--
-- BUSINESS INSIGHT:
-- Late deliveries are strongly associated with
-- lower customer satisfaction.
-- Average review scores are 2.02 points lower
-- for late deliveries.
-- Late deliveries have approximately 6.75 times
-- the negative review rate of on-time deliveries.
-- Although late orders represent approximately
-- 6.67% of reviewed orders in this comparison,
-- they account for 32.56% of negative reviews.
--
-- LIMITATIONS:
-- Eight reviewed orders are excluded due to missing
-- actual delivery dates.
-- This analysis identifies an association, not
-- a causal relationship.
-- Other factors may influence customer ratings.
-- =====================================================

WITH delivery_reviews AS (

    SELECT
        o.order_id,

        r.review_score,

        CASE
            WHEN DATE(o.order_delivered_customer_date)
                 <= DATE(o.order_estimated_delivery_date)
                THEN 'On time'
            ELSE 'Late'
        END AS delivery_status

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.reviews_order_level` AS r
        ON o.order_id = r.order_id

    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL

)

SELECT
    delivery_status,

    COUNT(*) AS reviewed_orders,

    ROUND(
        AVG(review_score),
        2
    ) AS average_review_score,

    COUNTIF(review_score BETWEEN 1 AND 2)
        AS negative_reviews,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(review_score BETWEEN 1 AND 2),
            COUNT(*)
        ) * 100,
        2
    ) AS negative_review_pct,

    COUNTIF(review_score BETWEEN 4 AND 5)
        AS positive_reviews,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(review_score BETWEEN 4 AND 5),
            COUNT(*)
        ) * 100,
        2
    ) AS positive_review_pct

FROM delivery_reviews

GROUP BY delivery_status

ORDER BY
    CASE
        WHEN delivery_status = 'On time' THEN 1
        ELSE 2
    END;




-- =====================================================
-- SECTION 4: CUSTOMER SATISFACTION BY STATE
-- =====================================================
-- PURPOSE:
-- Analyze customer satisfaction across Brazilian states.
-- Identify geographic differences in negative review
-- rates and delivery performance.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHOD:
-- Group reviewed delivered orders by customer state.
-- Use the latest answered review per order.
-- Include only orders with valid delivery dates,
-- estimated delivery dates, and review scores.
--
-- REVIEW CLASSIFICATION:
-- Negative: 1-2 stars.
-- Neutral: 3 stars.
-- Positive: 4-5 stars.
--
-- FINDINGS:
-- Customer satisfaction was analyzed across all
-- 27 Brazilian federative units.
--
-- STATES WITH THE HIGHEST NEGATIVE REVIEW RATES:
-- Alagoas (AL):
-- Reviewed orders: 393.
-- Negative review rate: 21.37%.
-- Late delivery rate: 20.87%.
--
-- Maranhao (MA):
-- Reviewed orders: 709.
-- Negative review rate: 20.03%.
-- Late delivery rate: 17.21%.
--
-- Sergipe (SE):
-- Reviewed orders: 331.
-- Negative review rate: 19.03%.
-- Late delivery rate: 15.11%.
--
-- RIO DE JANEIRO (RJ):
-- Reviewed orders: 12,172.
-- Negative reviews: 2,231 (18.33%).
-- Late delivery rate: 11.96%.
-- Average review score: 3.97 / 5.
--
-- SAO PAULO (SP):
-- Reviewed orders: 40,171.
-- Negative reviews: 4,284 (10.66%).
-- Late delivery rate: 4.44%.
-- Average review score: 4.25 / 5.
--
-- BUSINESS INSIGHT:
-- States with higher late-delivery rates often
-- have higher negative-review rates.
--
-- Rio de Janeiro has approximately 1.72 times
-- the negative-review rate of Sao Paulo.
-- Its average review score is also lower.
--
-- Rio de Janeiro is a priority for investigating
-- customer dissatisfaction due to its combination
-- of high order volume and elevated negative ratings.
--
-- Sao Paulo has a lower negative-review rate but
-- the largest absolute number of negative reviews
-- among the states analyzed.
-- Improving customer experience in Sao Paulo could
-- therefore benefit a larger number of orders.
--
-- LIMITATIONS:
-- The analysis identifies associations between
-- delivery performance and customer satisfaction,
-- not causal relationships.
--
-- Differences in product categories, seller quality,
-- logistics networks, and customer expectations
-- may also influence review scores.
--
-- States with small order volumes may have
-- less stable percentage estimates.
--
-- Percentages are calculated using reviewed
-- delivered orders with valid delivery dates.
-- =====================================================

WITH state_reviews AS (

    SELECT
        o.order_id,

        c.customer_state AS destination_state,

        r.review_score,

        CASE
            WHEN DATE(o.order_delivered_customer_date)
                 <= DATE(o.order_estimated_delivery_date)
                THEN 'On time'
            ELSE 'Late'
        END AS delivery_status

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.customers` AS c
        ON o.customer_id = c.customer_id

    INNER JOIN `cyclistic-493813.olist_business.reviews_order_level` AS r
        ON o.order_id = r.order_id

    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL

)

SELECT
    destination_state,

    COUNT(*) AS reviewed_orders,

    ROUND(
        AVG(review_score),
        2
    ) AS average_review_score,

    COUNTIF(review_score BETWEEN 1 AND 2)
        AS negative_reviews,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(review_score BETWEEN 1 AND 2),
            COUNT(*)
        ) * 100,
        2
    ) AS negative_review_pct,

    COUNTIF(delivery_status = 'Late')
        AS late_deliveries,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(delivery_status = 'Late'),
            COUNT(*)
        ) * 100,
        2
    ) AS late_delivery_pct

FROM state_reviews

GROUP BY destination_state

ORDER BY negative_review_pct DESC;
