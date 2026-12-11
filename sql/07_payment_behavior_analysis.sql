
-- =====================================================
-- PROJECT: OLIST E-COMMERCE BUSINESS ANALYTICS
-- FILE: 07_payment_behavior_analysis
-- =====================================================
-- PURPOSE:
-- Analyze customer payment methods, payment values,
-- and installment behavior.
--
-- DATASET: cyclistic-493813.olist_business
--
-- TABLES:
-- orders
-- payments
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHODOLOGY:
-- Focus on delivered orders.
-- Account for multiple payment records per order.
-- =====================================================


-- =====================================================
-- SECTION 1: PAYMENT METHOD DISTRIBUTION
-- =====================================================
-- PURPOSE:
-- Identify the most frequently used payment methods.
-- Calculate payment record counts, unique orders,
-- total payment values, and payment value shares.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHOD:
-- Join payments with delivered orders.
-- Group payment records by payment_type.
-- Calculate each method's share of total payment value.
--
-- FINDINGS:
-- Total payment records: 100,473.
-- Total payment value: BRL 15,375,875.44.
--
-- CREDIT CARD:
-- Payment records: 74,376.
-- Unique orders: 74,095.
-- Payment value: BRL 12,063,100.59 (78.45%).
--
-- BOLETO:
-- Payment records: 19,140.
-- Unique orders: 19,140.
-- Payment value: BRL 2,762,300.80 (17.97%).
--
-- VOUCHER:
-- Payment records: 5,473.
-- Unique orders: 3,670.
-- Payment value: BRL 342,294.66 (2.23%).
--
-- DEBIT CARD:
-- Payment records: 1,484.
-- Unique orders: 1,483.
-- Payment value: BRL 208,179.39 (1.35%).
--
-- BUSINESS INSIGHT:
-- Credit cards dominate payment value, accounting
-- for 78.45% of total recorded payments.
--
-- Boleto is the second-largest method at 17.97%.
-- Together, credit cards and boleto account for
-- 96.42% of total recorded payment value.
--
-- Voucher payments represent a smaller share
-- of value but frequently involve multiple records
-- associated with the same order.
--
-- LIMITATIONS:
-- Orders may contain multiple payment records
-- or use more than one payment method.
-- Unique order counts may therefore overlap
-- across payment methods.
--
-- Payment value is not equivalent to merchandise
-- revenue and may include freight or other charges.
-- =====================================================

SELECT
    p.payment_type,

    COUNT(*) AS payment_records,

    COUNT(DISTINCT p.order_id)
        AS unique_orders,

    ROUND(
        SUM(p.payment_value),
        2
    ) AS total_payment_value,

    ROUND(
        SAFE_DIVIDE(
            SUM(p.payment_value),
            SUM(SUM(p.payment_value)) OVER ()
        ) * 100,
        2
    ) AS share_of_payment_value_pct

FROM `cyclistic-493813.olist_business.payments` AS p

INNER JOIN `cyclistic-493813.olist_business.orders` AS o
    ON p.order_id = o.order_id

WHERE o.order_status = 'delivered'
  AND DATE(o.order_purchase_timestamp)
      BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'

GROUP BY p.payment_type

ORDER BY total_payment_value DESC;




-- =====================================================
-- SECTION 2: CREDIT CARD INSTALLMENT ANALYSIS
-- =====================================================
-- PURPOSE:
-- Analyze credit card installment behavior.
-- Identify the most common installment counts
-- and examine payment values by installment count.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHOD:
-- Focus on credit card payment records associated
-- with delivered orders.
-- Group payments by payment_installments.
-- Calculate payment counts, total values, average
-- values, and percentage distribution.
--
-- FINDINGS:
-- Total credit card payment records: 74,376.
-- Total credit card payment value: BRL 12,063,100.59.
--
-- SINGLE INSTALLMENT:
-- Payment records: 24,710 (33.22%).
-- Average payment value: BRL 95.63.
--
-- MULTIPLE INSTALLMENTS:
-- Payment records with 2+ installments: 49,664.
-- Share of credit card payments: 66.77%.
--
-- SELECTED INSTALLMENT COUNTS:
-- 2 installments: 12,050 records (16.20%).
-- Average payment value: BRL 126.55.
--
-- 3 installments: 10,130 records (13.62%).
-- Average payment value: BRL 142.05.
--
-- 4 installments: 6,869 records (9.24%).
-- Average payment value: BRL 163.70.
--
-- 5 installments: 5,079 records (6.83%).
-- Average payment value: BRL 182.18.
--
-- 6 installments: 3,789 records (5.09%).
-- Average payment value: BRL 208.68.
--
-- 8 installments: 4,133 records (5.56%).
-- Average payment value: BRL 306.30.
--
-- 10 installments: 5,116 records (6.88%).
-- Average payment value: BRL 410.53.
--
-- DATA QUALITY NOTE:
-- Two credit card payment records have zero
-- installments, totaling BRL 188.63.
-- These records are retained and documented.
--
-- BUSINESS INSIGHT:
-- Multiple-installment payments are common,
-- representing 66.77% of credit card payment records.
--
-- Higher installment counts are generally associated
-- with higher average payment values.
--
-- Average payment value increases from BRL 95.63
-- for one installment to BRL 410.53 for ten
-- installments, approximately 4.29 times higher.
--
-- Ten-installment payments account for 6.88%
-- of credit card payment records.
--
-- These findings suggest that installment options
-- may be particularly relevant for larger purchases.
--
-- LIMITATIONS:
-- The analysis is based on payment records rather
-- than complete order-level purchase values.
-- Some orders contain multiple payment records.
--
-- The association between payment value and
-- installment count does not establish causation.
--
-- Unusual installment values may have small
-- sample sizes and should be interpreted carefully.
-- =====================================================

WITH credit_card_payments AS (

    SELECT
        p.order_id,

        p.payment_installments,

        p.payment_value

    FROM `cyclistic-493813.olist_business.payments` AS p

    INNER JOIN `cyclistic-493813.olist_business.orders` AS o
        ON p.order_id = o.order_id

    WHERE p.payment_type = 'credit_card'
      AND o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'

)

SELECT
    payment_installments,

    COUNT(*) AS payment_records,

    COUNT(DISTINCT order_id)
        AS unique_orders,

    ROUND(
        SUM(payment_value),
        2
    ) AS total_payment_value,

    ROUND(
        AVG(payment_value),
        2
    ) AS average_payment_value,

    ROUND(
        SAFE_DIVIDE(
            COUNT(*),
            SUM(COUNT(*)) OVER ()
        ) * 100,
        2
    ) AS percentage_of_credit_card_payments

FROM credit_card_payments

GROUP BY payment_installments

ORDER BY payment_installments;




-- =====================================================
-- SECTION 3: PAYMENT BEHAVIOR BY ORDER VALUE
-- =====================================================
-- PURPOSE:
-- Investigate the relationship between order payment
-- value and credit card installment behavior.
-- Determine whether higher-value orders are more
-- likely to use multiple installments.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- METHOD:
-- Aggregate payment records at the order level.
-- Include delivered orders with exactly one
-- credit card payment record and no other payments.
-- Exclude zero installments and nonpositive values.
-- Group orders into five payment-value ranges.
--
-- FINDINGS:
-- Total eligible orders analyzed: 71,638.
--
-- UNDER BRL 100:
-- Orders: 32,665.
-- Average order payment: BRL 60.97.
-- Average installments: 2.38.
-- Multiple-installment orders: 16,647 (50.96%).
--
-- BRL 100-199:
-- Orders: 23,600.
-- Average order payment: BRL 142.38.
-- Average installments: 3.80.
-- Multiple-installment orders: 18,381 (77.89%).
--
-- BRL 200-399:
-- Orders: 10,762.
-- Average order payment: BRL 270.75.
-- Average installments: 5.06.
-- Multiple-installment orders: 9,344 (86.82%).
--
-- BRL 400-799:
-- Orders: 3,241.
-- Average order payment: BRL 545.70.
-- Average installments: 6.46.
-- Multiple-installment orders: 2,935 (90.56%).
--
-- BRL 800+:
-- Orders: 1,370.
-- Average order payment: BRL 1,308.98.
-- Average installments: 7.63.
-- Multiple-installment orders: 1,261 (92.04%).
--
-- BUSINESS INSIGHT:
-- Higher order payment values are strongly associated
-- with greater use of multiple installments.
--
-- Multiple-installment usage increases from 50.96%
-- for orders below BRL 100 to 92.04% for orders
-- valued at BRL 800 or more.
--
-- This represents a 41.08 percentage-point difference.
--
-- Average installment count also rises consistently
-- across the payment-value groups, from 2.38 to 7.63.
--
-- Installment payments are common even among
-- smaller purchases, suggesting that installment
-- options are relevant across multiple price levels.
--
-- LIMITATIONS:
-- The analysis includes only orders with exactly one
-- credit card payment record and no other payments.
-- Mixed-payment and multi-record orders are excluded.
--
-- Total order payment includes recorded payment value,
-- which may include freight and other charges.
--
-- The relationship is associative, not causal.
-- It does not establish that installment availability
-- causes customers to spend more.
-- =====================================================

WITH order_payments AS (

    SELECT
        p.order_id,

        SUM(p.payment_value) AS total_order_payment,

        COUNT(*) AS payment_records,

        COUNTIF(p.payment_type = 'credit_card')
            AS credit_card_records,

        MAX(
            IF(
                p.payment_type = 'credit_card',
                p.payment_installments,
                NULL
            )
        ) AS payment_installments

    FROM `cyclistic-493813.olist_business.payments` AS p

    INNER JOIN `cyclistic-493813.olist_business.orders` AS o
        ON p.order_id = o.order_id

    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'

    GROUP BY p.order_id

),

order_value_groups AS (

    SELECT
        order_id,

        total_order_payment,

        payment_installments,

        CASE
            WHEN total_order_payment < 100
                THEN 'Under R$100'
            WHEN total_order_payment < 200
                THEN 'R$100-199'
            WHEN total_order_payment < 400
                THEN 'R$200-399'
            WHEN total_order_payment < 800
                THEN 'R$400-799'
            ELSE 'R$800+'
        END AS order_value_group,

        CASE
            WHEN total_order_payment < 100 THEN 1
            WHEN total_order_payment < 200 THEN 2
            WHEN total_order_payment < 400 THEN 3
            WHEN total_order_payment < 800 THEN 4
            ELSE 5
        END AS sort_order

    FROM order_payments

    WHERE payment_records = 1
      AND credit_card_records = 1
      AND payment_installments >= 1
      AND total_order_payment > 0

)

SELECT
    order_value_group,

    COUNT(*) AS total_orders,

    ROUND(
        AVG(total_order_payment),
        2
    ) AS average_order_payment,

    ROUND(
        AVG(payment_installments),
        2
    ) AS average_installments,

    COUNTIF(payment_installments = 1)
        AS single_installment_orders,

    COUNTIF(payment_installments > 1)
        AS multiple_installment_orders,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(payment_installments > 1),
            COUNT(*)
        ) * 100,
        2
    ) AS multiple_installment_pct

FROM order_value_groups

GROUP BY order_value_group, sort_order

ORDER BY sort_order;
