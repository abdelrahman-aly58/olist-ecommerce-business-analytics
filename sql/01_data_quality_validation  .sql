
-- =========================================================
-- PROJECT: OLIST E-COMMERCE BUSINESS ANALYTICS
-- FILE: 01_data_quality_validation
-- =========================================================
-- PURPOSE:
-- Assess data quality, consistency, and relationships
-- before conducting business performance analysis.
--

-- DATASET: cyclistic-493813.olist_business
--
-- TABLES:
-- customers
-- orders
-- order_items
-- products
-- category_translation
-- sellers
-- geolocation
-- geolocation_cleaned
-- payments
-- reviews
-- reviews_order_level
--
-- METHODOLOGY:
-- Validate record counts, unique identifiers, missing
-- values, duplicate records, and invalid financial data.
-- Verify relationships between customers, orders,
-- and order items using SQL joins.
-- Examine order statuses, monthly data coverage,
-- and potential reporting-period limitations.
--
-- FINDINGS:
-- Customers table: 99,441 records.
-- Orders table: 99,441 records.
-- Order items table: 112,650 records.
-- No duplicated order-item keys were identified.
-- No orphan order items were identified.
-- No orders were found without matching customers.
-- 775 orders have no corresponding item records,
-- primarily canceled or unavailable orders.
-- November 2016 has no delivered orders.
-- Delivered-order activity in 2016 is sparse.
-- January 2017 through August 2018 provides
-- 20 consecutive months with delivered-order activity.
--
-- BUSINESS INSIGHT:
-- The validation supports using delivered orders
-- for merchandise sales and customer analysis.
-- Orders without items are mainly associated with
-- non-delivered statuses.
-- Sparse 2016 activity makes that period unsuitable
-- for regular monthly performance comparisons.
--
-- LIMITATIONS:
-- Full calendar-month coverage does not guarantee
-- that every order has reached its final status.
-- Recent purchase cohorts may have incomplete
-- delivery outcomes.
-- Data-quality checks do not establish that every
-- recorded value reflects an actual transaction.
-- The analysis is based on the available dataset
-- and does not independently verify source records.
-- =========================================================



-- =========================================================
-- SECTION 1: CUSTOMERS DATA VALIDATION
-- =========================================================
-- PURPOSE:
-- Check record counts, unique customers, missing values,
-- and ZIP code formatting.
-- =========================================================

SELECT
    COUNT(*) AS total_customer_rows,

    COUNT(DISTINCT customer_id) AS unique_customer_ids,

    COUNT(DISTINCT customer_unique_id) AS unique_customers,

    COUNTIF(customer_id IS NULL) AS missing_customer_ids,

    COUNTIF(customer_unique_id IS NULL) AS missing_unique_ids,

    COUNTIF(customer_zip_code_prefix IS NULL)
        AS missing_zip_codes,

    COUNTIF(
        LENGTH(customer_zip_code_prefix) != 5
    ) AS invalid_zip_lengths

FROM `cyclistic-493813.olist_business.customers`;



-- =========================================================
-- SECTION 2: ORDERS DATA VALIDATION
-- =========================================================
-- PURPOSE:
-- Check order uniqueness, missing values, and date range.
-- =========================================================

SELECT
    COUNT(*) AS total_orders,

    COUNT(DISTINCT order_id) AS unique_orders,

    COUNTIF(order_id IS NULL) AS missing_order_ids,

    COUNTIF(customer_id IS NULL) AS missing_customer_ids,

    COUNTIF(order_status IS NULL) AS missing_order_status,

    COUNTIF(order_purchase_timestamp IS NULL)
        AS missing_purchase_dates,

    MIN(order_purchase_timestamp) AS first_order_date,

    MAX(order_purchase_timestamp) AS last_order_date

FROM `cyclistic-493813.olist_business.orders`;



-- =========================================================
-- SECTION 3: ORDER STATUS DISTRIBUTION
-- =========================================================
-- PURPOSE:
-- Understand the number and percentage of orders
-- belonging to each status.
-- =========================================================

SELECT
    order_status,

    COUNT(*) AS total_orders,

    ROUND(
        SAFE_DIVIDE(
            COUNT(*),
            SUM(COUNT(*)) OVER ()
        ) * 100,
        2
    ) AS percentage_of_orders

FROM `cyclistic-493813.olist_business.orders`

GROUP BY order_status

ORDER BY total_orders DESC;



-- =========================================================
-- SECTION 4: ORDER ITEMS DATA VALIDATION
-- =========================================================
-- PURPOSE:
-- Check item counts, products, sellers, missing values,
-- and potentially invalid financial values.
-- =========================================================

SELECT
    COUNT(*) AS total_item_rows,

    COUNT(DISTINCT order_id) AS orders_with_items,

    COUNT(DISTINCT product_id) AS unique_products,

    COUNT(DISTINCT seller_id) AS unique_sellers,

    COUNTIF(order_id IS NULL) AS missing_order_ids,

    COUNTIF(order_item_id IS NULL) AS missing_item_ids,

    COUNTIF(product_id IS NULL) AS missing_product_ids,

    COUNTIF(seller_id IS NULL) AS missing_seller_ids,

    COUNTIF(price IS NULL) AS missing_prices,

    COUNTIF(price < 0) AS negative_prices,

    COUNTIF(freight_value IS NULL)
        AS missing_freight_values,

    COUNTIF(freight_value < 0)
        AS negative_freight_values

FROM `cyclistic-493813.olist_business.order_items`;



-- =========================================================
-- SECTION 5: DUPLICATE ORDER ITEM VALIDATION
-- =========================================================
-- PURPOSE:
-- Verify that the combination of order_id and
-- order_item_id uniquely identifies each item row.
-- =========================================================

WITH item_key_counts AS (

    SELECT
        order_id,
        order_item_id,
        COUNT(*) AS row_count

    FROM `cyclistic-493813.olist_business.order_items`

    GROUP BY order_id, order_item_id

)

SELECT
    COUNTIF(row_count > 1) AS duplicated_item_keys,

    COALESCE(
        SUM(
            IF(row_count > 1, row_count - 1, 0)
        ),
        0
    ) AS extra_duplicate_rows

FROM item_key_counts;



-- =========================================================
-- SECTION 6: ORDERS - CUSTOMERS RELATIONSHIP VALIDATION
-- =========================================================
-- PURPOSE:
-- Check whether every order has a matching customer.
-- Also verify that the JOIN does not multiply order rows.
-- =========================================================

SELECT
    COUNT(*) AS total_joined_rows,

    COUNT(DISTINCT o.order_id) AS unique_orders,

    COUNTIF(c.customer_id IS NOT NULL) AS matched_orders,

    COUNTIF(c.customer_id IS NULL) AS unmatched_orders

FROM `cyclistic-493813.olist_business.orders` AS o

LEFT JOIN `cyclistic-493813.olist_business.customers` AS c
    ON o.customer_id = c.customer_id;



-- =========================================================
-- SECTION 7: ORDERS WITHOUT ORDER ITEMS
-- =========================================================
-- PURPOSE:
-- Identify orders without item records and analyze
-- their order statuses.
-- =========================================================

SELECT
    o.order_status,

    COUNT(*) AS orders_without_items

FROM `cyclistic-493813.olist_business.orders` AS o

LEFT JOIN (
    SELECT DISTINCT order_id
    FROM `cyclistic-493813.olist_business.order_items`
) AS i
    ON o.order_id = i.order_id

WHERE i.order_id IS NULL

GROUP BY o.order_status

ORDER BY orders_without_items DESC;



-- =========================================================
-- SECTION 8: ORPHAN ORDER ITEMS VALIDATION
-- =========================================================
-- PURPOSE:
-- Identify order items that do not have a matching
-- order in the Orders table.
-- =========================================================

SELECT
    COUNT(*) AS orphan_item_rows,

    COUNT(DISTINCT i.order_id) AS orphan_order_ids

FROM `cyclistic-493813.olist_business.order_items` AS i

LEFT JOIN `cyclistic-493813.olist_business.orders` AS o
    ON i.order_id = o.order_id

WHERE o.order_id IS NULL;



-- =========================================================
-- SECTION 9: MONTHLY DATA COVERAGE VALIDATION
-- =========================================================
-- PURPOSE:
-- Check for missing months in delivered order data.
-- Identify potentially incomplete reporting periods.
--
-- FINDINGS:
-- 23 months with delivered-order activity.
-- November 2016 has no delivered orders.
-- No other gaps were identified.
-- Delivered-order activity in 2016 is sparse.
-- =========================================================

WITH monthly_orders AS (

    SELECT
        DATE_TRUNC(
            DATE(order_purchase_timestamp),
            MONTH
        ) AS purchase_month,

        COUNT(*) AS delivered_orders,

        MIN(DATE(order_purchase_timestamp))
            AS first_purchase_date,

        MAX(DATE(order_purchase_timestamp))
            AS last_purchase_date

    FROM `cyclistic-493813.olist_business.orders`

    WHERE order_status = 'delivered'
      AND order_purchase_timestamp IS NOT NULL

    GROUP BY purchase_month

)

SELECT
    purchase_month,

    delivered_orders,

    first_purchase_date,

    last_purchase_date,

    DATE_DIFF(
        purchase_month,
        LAG(purchase_month) OVER (
            ORDER BY purchase_month
        ),
        MONTH
    ) AS months_since_previous

FROM monthly_orders

ORDER BY purchase_month;



-- =========================================================
-- SECTION 10: FINAL REPORTING PERIOD VALIDATION
-- =========================================================
-- PURPOSE:
-- Check final-month purchase coverage and order status.
-- Identify potential incomplete delivery cohorts.
--
-- FINDINGS:
-- July and August 2018 have purchase records through
-- the last calendar day of each month.
-- August's last delivered-status purchase was Aug 29.
-- September and October 2018 have no delivered orders.
-- August is retained with a reporting limitation noted.
-- =========================================================

SELECT
    DATE_TRUNC(
        DATE(order_purchase_timestamp),
        MONTH
    ) AS purchase_month,

    COUNT(*) AS total_orders,

    COUNTIF(
        order_status = 'delivered'
    ) AS delivered_orders,

    COUNTIF(
        order_status != 'delivered'
    ) AS non_delivered_orders,

    MIN(
        DATE(order_purchase_timestamp)
    ) AS first_purchase_date,

    MAX(
        DATE(order_purchase_timestamp)
    ) AS last_purchase_date,

    MAX(
        IF(
            order_status = 'delivered',
            DATE(order_purchase_timestamp),
            NULL
        )
    ) AS last_delivered_purchase_date

FROM `cyclistic-493813.olist_business.orders`

WHERE order_purchase_timestamp IS NOT NULL
  AND DATE(order_purchase_timestamp) >= DATE '2018-07-01'

GROUP BY purchase_month

ORDER BY purchase_month;



-- =========================================================
-- SECTION 11: PRODUCTS DATA VALIDATION
-- =========================================================
-- Check product uniqueness, missing categories,
-- and invalid product weights.
--
-- FINDINGS:
-- 32,951 unique products.
-- 610 products have missing categories.
-- 2 products have missing weights.
-- 4 products have nonpositive weights.
-- =========================================================

SELECT
    COUNT(*) AS total_products,

    COUNT(DISTINCT product_id) AS unique_products,

    COUNTIF(product_id IS NULL) AS missing_product_ids,

    COUNTIF(product_category_name IS NULL)
        AS missing_categories,

    COUNTIF(product_weight_g IS NULL)
        AS missing_weights,

    COUNTIF(product_weight_g <= 0)
        AS invalid_weights

FROM `cyclistic-493813.olist_business.products`;


-- =========================================================
-- SECTION 12: CATEGORY TRANSLATION VALIDATION
-- =========================================================
-- Check category uniqueness and missing translations.
--
-- FINDINGS:
-- 73 unique categories after adding 2 translations.
-- No missing category names or English translations.
-- =========================================================

SELECT
    COUNT(*) AS total_rows,

    COUNT(DISTINCT product_category_name)
        AS unique_categories,

    COUNTIF(product_category_name IS NULL)
        AS missing_category_names,

    COUNTIF(product_category_name_english IS NULL)
        AS missing_translations

FROM `cyclistic-493813.olist_business.category_translation`;


-- =========================================================
-- SECTION 13: ORDER ITEMS - PRODUCTS RELATIONSHIP
-- =========================================================
-- Verify that every order item has a matching product.
--
-- FINDINGS:
-- All 112,650 order items match existing products.
-- No unmatched order items were identified.
-- =========================================================

SELECT
    COUNT(*) AS total_order_items,

    COUNTIF(p.product_id IS NOT NULL)
        AS matched_order_items,

    COUNTIF(p.product_id IS NULL)
        AS unmatched_order_items

FROM `cyclistic-493813.olist_business.order_items` AS i

LEFT JOIN `cyclistic-493813.olist_business.products` AS p
    ON i.product_id = p.product_id;


-- =========================================================
-- SECTION 14: PRODUCTS - CATEGORY TRANSLATION
-- =========================================================
-- Check missing product categories and unmatched
-- English translations.
--
-- FINDINGS:
-- 610 products have no category assigned.
-- All non-null categories now have translations.
-- =========================================================

SELECT
    COUNT(*) AS total_products,

    COUNTIF(p.product_category_name IS NULL)
        AS missing_categories,

    COUNTIF(
        p.product_category_name IS NOT NULL
        AND t.product_category_name IS NULL
    ) AS unmatched_categories

FROM `cyclistic-493813.olist_business.products` AS p

LEFT JOIN `cyclistic-493813.olist_business.category_translation` AS t
    ON p.product_category_name = t.product_category_name;



-- =========================================================
-- SECTION 15: PRODUCT CATEGORY SALES RECONCILIATION
-- =========================================================
-- PURPOSE:
-- Verify that joining orders, order_items, products,
-- and category_translation preserves merchandise sales.
--
-- FINDINGS:
-- Delivered item rows: 110,197.
-- Total merchandise value: BRL 13,221,498.11.
-- Matches the overall sales analysis.
-- =========================================================

SELECT
    COUNT(*) AS delivered_item_rows,

    ROUND(
        SUM(i.price), 2
    ) AS total_merchandise_value

FROM `cyclistic-493813.olist_business.order_items` AS i

INNER JOIN `cyclistic-493813.olist_business.orders` AS o
    ON i.order_id = o.order_id

LEFT JOIN `cyclistic-493813.olist_business.products` AS p
    ON i.product_id = p.product_id

LEFT JOIN `cyclistic-493813.olist_business.category_translation` AS t
    ON p.product_category_name = t.product_category_name

WHERE o.order_status = 'delivered';



-- =========================================================
-- SECTION 16: SELLERS DATA VALIDATION
-- =========================================================
-- Check seller uniqueness and location data quality.
--
-- FINDINGS:
-- 3,095 unique sellers.
-- No missing values or invalid ZIP-code lengths.
-- =========================================================

SELECT
    COUNT(*) AS total_sellers,

    COUNT(DISTINCT seller_id) AS unique_sellers,

    COUNTIF(seller_id IS NULL)
        AS missing_seller_ids,

    COUNTIF(seller_zip_code_prefix IS NULL)
        AS missing_zip_codes,

    COUNTIF(LENGTH(seller_zip_code_prefix) != 5)
        AS invalid_zip_lengths,

    COUNTIF(seller_city IS NULL)
        AS missing_cities,

    COUNTIF(seller_state IS NULL)
        AS missing_states

FROM `cyclistic-493813.olist_business.sellers`;


-- =========================================================
-- SECTION 17: GEOLOCATION DATA VALIDATION
-- =========================================================
-- Check ZIP codes, coordinates, and missing values.
--
-- FINDINGS:
-- 1,000,163 geolocation records.
-- 19,015 unique ZIP-code prefixes.
-- No missing or globally invalid coordinates.
-- =========================================================

SELECT
    COUNT(*) AS total_rows,

    COUNT(DISTINCT geolocation_zip_code_prefix)
        AS unique_zip_codes,

    COUNTIF(geolocation_zip_code_prefix IS NULL)
        AS missing_zip_codes,

    COUNTIF(LENGTH(geolocation_zip_code_prefix) != 5)
        AS invalid_zip_lengths,

    COUNTIF(geolocation_lat IS NULL)
        AS missing_latitudes,

    COUNTIF(geolocation_lng IS NULL)
        AS missing_longitudes,

    COUNTIF(
        geolocation_lat NOT BETWEEN -90 AND 90
        OR geolocation_lng NOT BETWEEN -180 AND 180
    ) AS invalid_coordinates

FROM `cyclistic-493813.olist_business.geolocation`;


-- =========================================================
-- SECTION 18: ORDER ITEMS - SELLERS RELATIONSHIP
-- =========================================================
-- Verify that every order item has a matching seller.
--
-- FINDINGS:
-- All 112,650 order items match existing sellers.
-- No unmatched order items were identified.
-- =========================================================

SELECT
    COUNT(*) AS total_order_items,

    COUNTIF(s.seller_id IS NOT NULL)
        AS matched_order_items,

    COUNTIF(s.seller_id IS NULL)
        AS unmatched_order_items

FROM `cyclistic-493813.olist_business.order_items` AS i

LEFT JOIN `cyclistic-493813.olist_business.sellers` AS s
    ON i.seller_id = s.seller_id;


-- =========================================================
-- SECTION 19: GEOLOCATION ZIP-CODE DISTRIBUTION
-- =========================================================
-- Identify ZIP-code prefixes with multiple records.
--
-- FINDINGS:
-- 19,015 unique ZIP-code prefixes.
-- 17,972 prefixes have multiple records.
-- Maximum records per prefix: 1,146.
-- Average records per prefix: 52.60.
--
-- NOTE:
-- Geolocation must be aggregated to one record per
-- ZIP-code prefix before joining to business tables.
-- =========================================================

WITH zip_counts AS (

    SELECT
        geolocation_zip_code_prefix,

        COUNT(*) AS records_per_zip

    FROM `cyclistic-493813.olist_business.geolocation`

    GROUP BY geolocation_zip_code_prefix

)

SELECT
    COUNT(*) AS unique_zip_codes,

    COUNTIF(records_per_zip > 1)
        AS zip_codes_with_multiple_records,

    MAX(records_per_zip)
        AS maximum_records_per_zip,

    ROUND(
        AVG(records_per_zip), 2
    ) AS average_records_per_zip

FROM zip_counts;


-- =====================================================
-- SECTION 20: GEOLOCATION ZIP-CODE COVERAGE
-- =====================================================
-- Check customer and seller ZIP-code coverage.
--
-- FINDINGS:
-- Customers: 99.72% matched; 278 unmatched.
-- Sellers: 99.77% matched; 7 unmatched.
-- =====================================================

WITH geo_zip_codes AS (

    SELECT DISTINCT
        geolocation_zip_code_prefix AS zip_code

    FROM `cyclistic-493813.olist_business.geolocation`

),

zip_coverage AS (

    SELECT
        'Customers' AS source_table,

        COUNT(*) AS total_records,

        COUNTIF(g.zip_code IS NOT NULL)
            AS matched_records,

        COUNTIF(g.zip_code IS NULL)
            AS unmatched_records

    FROM `cyclistic-493813.olist_business.customers` AS c

    LEFT JOIN geo_zip_codes AS g
        ON c.customer_zip_code_prefix = g.zip_code

    UNION ALL

    SELECT
        'Sellers' AS source_table,

        COUNT(*) AS total_records,

        COUNTIF(g.zip_code IS NOT NULL)
            AS matched_records,

        COUNTIF(g.zip_code IS NULL)
            AS unmatched_records

    FROM `cyclistic-493813.olist_business.sellers` AS s

    LEFT JOIN geo_zip_codes AS g
        ON s.seller_zip_code_prefix = g.zip_code

)

SELECT
    source_table,

    total_records,

    matched_records,

    unmatched_records,

    ROUND(
        SAFE_DIVIDE(
            matched_records,
            total_records
        ) * 100,
        2
    ) AS match_rate_pct

FROM zip_coverage

ORDER BY source_table;



-- =========================================================
-- SECTION 21: GEOLOCATION COORDINATE QUALITY
-- =========================================================
-- PURPOSE:
-- Identify coordinates outside approximate
-- geographic boundaries for Brazil.
--
-- FINDINGS:
-- Total records: 1,000,163.
-- Within approximate bounds: 1,000,134.
-- Outside approximate bounds: 29.
--
-- NOTE:
-- The bounding box is a screening method, not a
-- guarantee of geographic accuracy.
-- =========================================================

SELECT
    COUNT(*) AS total_records,

    COUNTIF(
        geolocation_lat BETWEEN -35 AND 6
        AND geolocation_lng BETWEEN -75 AND -30
    ) AS records_within_bounds,

    COUNTIF(
        NOT (
            geolocation_lat BETWEEN -35 AND 6
            AND geolocation_lng BETWEEN -75 AND -30
        )
    ) AS records_outside_bounds,

    MIN(geolocation_lat) AS minimum_latitude,

    MAX(geolocation_lat) AS maximum_latitude,

    MIN(geolocation_lng) AS minimum_longitude,

    MAX(geolocation_lng) AS maximum_longitude

FROM `cyclistic-493813.olist_business.geolocation`;


-- =========================================================
-- SECTION 22: CLEANED GEOLOCATION DATA VALIDATION
-- =========================================================
-- PURPOSE:
-- Validate ZIP-code uniqueness and coordinate quality
-- after creating geolocation_cleaned.
--
-- FINDINGS:
-- 19,011 unique ZIP-code prefixes.
-- 1,000,134 original coordinate records retained.
-- 29 suspicious coordinate records excluded.
-- 4 ZIP-code prefixes lost during cleaning.
-- No coordinates outside screening boundaries.
-- =========================================================

SELECT
    COUNT(*) AS total_zip_codes,

    COUNT(DISTINCT zip_code_prefix)
        AS unique_zip_codes,

    SUM(records_used)
        AS original_records_retained,

    COUNTIF(
        latitude NOT BETWEEN -35 AND 6
        OR longitude NOT BETWEEN -75 AND -30
    ) AS coordinates_outside_bounds

FROM `cyclistic-493813.olist_business.geolocation_cleaned`;


-- =========================================================
-- SECTION 23: CLEANED GEOLOCATION ZIP-CODE COVERAGE
-- =========================================================
-- PURPOSE:
-- Validate customer and seller ZIP-code coverage
-- after cleaning geographic coordinates.
--
-- FINDINGS:
-- Customers: 99,162 matched, 279 unmatched (99.72%).
-- Sellers: 3,088 matched, 7 unmatched (99.77%).
-- One additional customer lost geographic coverage.
-- Seller coverage remained unchanged.
-- =========================================================

WITH zip_coverage AS (

    SELECT
        'Customers' AS source_table,

        COUNT(*) AS total_records,

        COUNTIF(g.zip_code_prefix IS NOT NULL)
            AS matched_records,

        COUNTIF(g.zip_code_prefix IS NULL)
            AS unmatched_records

    FROM `cyclistic-493813.olist_business.customers` AS c

    LEFT JOIN `cyclistic-493813.olist_business.geolocation_cleaned` AS g
        ON c.customer_zip_code_prefix = g.zip_code_prefix

    UNION ALL

    SELECT
        'Sellers' AS source_table,

        COUNT(*) AS total_records,

        COUNTIF(g.zip_code_prefix IS NOT NULL)
            AS matched_records,

        COUNTIF(g.zip_code_prefix IS NULL)
            AS unmatched_records

    FROM `cyclistic-493813.olist_business.sellers` AS s

    LEFT JOIN `cyclistic-493813.olist_business.geolocation_cleaned` AS g
        ON s.seller_zip_code_prefix = g.zip_code_prefix

)

SELECT
    source_table,

    total_records,

    matched_records,

    unmatched_records,

    ROUND(
        SAFE_DIVIDE(
            matched_records,
            total_records
        ) * 100,
        2
    ) AS match_rate_pct

FROM zip_coverage

ORDER BY source_table;



-- =========================================================
-- SECTION 24: MULTI-SELLER ORDERS VALIDATION
-- =========================================================
-- PURPOSE:
-- Identify delivered orders containing products
-- from multiple sellers.
-- Prevent double-counting in geographic analysis.
--
-- FINDINGS:
-- Total delivered orders: 96,478.
-- Single-seller orders: 95,203 (98.68%).
-- Multi-seller orders: 1,275 (1.32%).
-- Maximum sellers per order: 5.
--
-- ANALYSIS DECISION:
-- Use single-seller orders for the initial
-- seller-to-customer distance analysis.
-- Retain multi-seller orders in other analyses.
-- =========================================================

WITH order_sellers AS (

    SELECT
        o.order_id,

        COUNT(DISTINCT i.seller_id)
            AS seller_count

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN `cyclistic-493813.olist_business.order_items` AS i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY o.order_id

)

SELECT
    COUNT(*) AS delivered_orders,

    COUNTIF(seller_count = 1)
        AS single_seller_orders,

    COUNTIF(seller_count > 1)
        AS multi_seller_orders,

    MAX(seller_count)
        AS maximum_sellers_per_order,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(seller_count > 1),
            COUNT(*)
        ) * 100,
        2
    ) AS multi_seller_pct

FROM order_sellers;



-- =========================================================
-- SECTION 25: SINGLE-SELLER GEOGRAPHIC COVERAGE
-- =========================================================
-- PURPOSE:
-- Verify geographic coordinate availability for
-- single-seller delivered orders.
-- Prevent double-counting in geographic analysis.
--
-- REPORTING PERIOD:
-- January 2017 - August 2018.
--
-- FINDINGS:
-- Single-seller delivered orders: 94,939.
-- Missing customer coordinates: 259.
-- Missing seller coordinates: 213.
-- Orders with both locations: 94,468.
-- Geographic coverage: 99.50%.
--
-- ANALYSIS DECISION:
-- Use orders with both seller and customer coordinates
-- for geographic distance analysis.
-- Exclude multi-seller orders from this specific analysis.
-- =========================================================

WITH single_seller_orders AS (

    SELECT
        i.order_id,

        MIN(i.seller_id) AS seller_id

    FROM `cyclistic-493813.olist_business.order_items` AS i

    GROUP BY i.order_id

    HAVING COUNT(DISTINCT i.seller_id) = 1

),

order_locations AS (

    SELECT
        o.order_id,

        cg.latitude AS customer_latitude,

        cg.longitude AS customer_longitude,

        sg.latitude AS seller_latitude,

        sg.longitude AS seller_longitude

    FROM `cyclistic-493813.olist_business.orders` AS o

    INNER JOIN single_seller_orders AS os
        ON o.order_id = os.order_id

    INNER JOIN `cyclistic-493813.olist_business.customers` AS c
        ON o.customer_id = c.customer_id

    INNER JOIN `cyclistic-493813.olist_business.sellers` AS s
        ON os.seller_id = s.seller_id

    LEFT JOIN `cyclistic-493813.olist_business.geolocation_cleaned` AS cg
        ON c.customer_zip_code_prefix = cg.zip_code_prefix

    LEFT JOIN `cyclistic-493813.olist_business.geolocation_cleaned` AS sg
        ON s.seller_zip_code_prefix = sg.zip_code_prefix

    WHERE o.order_status = 'delivered'
      AND DATE(o.order_purchase_timestamp)
          BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'

)

SELECT
    COUNT(*) AS single_seller_delivered_orders,

    COUNTIF(customer_latitude IS NULL)
        AS missing_customer_coordinates,

    COUNTIF(seller_latitude IS NULL)
        AS missing_seller_coordinates,

    COUNTIF(
        customer_latitude IS NOT NULL
        AND customer_longitude IS NOT NULL
        AND seller_latitude IS NOT NULL
        AND seller_longitude IS NOT NULL
    ) AS orders_with_both_locations,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(
                customer_latitude IS NOT NULL
                AND customer_longitude IS NOT NULL
                AND seller_latitude IS NOT NULL
                AND seller_longitude IS NOT NULL
            ),
            COUNT(*)
        ) * 100,
        2
    ) AS geographic_coverage_pct

FROM order_locations;



-- =====================================================
-- SECTION 26: PAYMENTS DATA VALIDATION
-- =====================================================
-- PURPOSE:
-- Validate payment record counts, missing values,
-- and total recorded payment value.
--
-- FINDINGS:
-- Total payment records: 103,886.
-- Unique orders with payments: 99,440.
-- Missing order IDs: 0.
-- Missing payment values: 0.
-- Total payment value: BRL 16,008,872.12.
-- =====================================================

SELECT
    COUNT(*) AS total_payment_records,

    COUNT(DISTINCT order_id) AS unique_orders,

    COUNTIF(order_id IS NULL) AS missing_order_ids,

    COUNTIF(payment_value IS NULL)
        AS missing_payment_values,

    ROUND(SUM(payment_value), 2)
        AS total_payment_value

FROM `cyclistic-493813.olist_business.payments`;




-- =====================================================
-- SECTION 27: PAYMENTS AND ORDERS RELATIONSHIP
-- =====================================================
-- PURPOSE:
-- Validate the relationship between payments and orders.
-- Identify orders with missing or multiple payments
-- and check payment sequence uniqueness.
--
-- FINDINGS:
-- Total orders: 99,441.
-- Orders without payments: 1.
-- Single-payment orders: 96,479.
-- Multiple-payment orders: 2,961.
-- Maximum payments per order: 29.
-- Unmatched payment order IDs: 0.
-- Duplicate or missing payment sequences flagged: 0.
--
-- ANALYSIS DECISION:
-- Aggregate payments by order_id before joining
-- with order-level tables to avoid double-counting.
-- =====================================================

WITH payments_per_order AS (

    SELECT
        order_id,

        COUNT(*) AS payment_records,

        COUNT(DISTINCT payment_sequential)
            AS unique_payment_sequences

    FROM `cyclistic-493813.olist_business.payments`

    GROUP BY order_id

),

orders_with_payments AS (

    SELECT
        o.order_id,

        p.payment_records

    FROM `cyclistic-493813.olist_business.orders` AS o

    LEFT JOIN payments_per_order AS p
        ON o.order_id = p.order_id

)

SELECT
    COUNT(*) AS total_orders,

    COUNTIF(payment_records IS NULL)
        AS orders_without_payments,

    COUNTIF(payment_records = 1)
        AS single_payment_orders,

    COUNTIF(payment_records > 1)
        AS multiple_payment_orders,

    MAX(payment_records)
        AS maximum_payments_per_order,

    (
        SELECT COUNT(*)

        FROM payments_per_order AS p

        LEFT JOIN `cyclistic-493813.olist_business.orders` AS o
            ON p.order_id = o.order_id

        WHERE o.order_id IS NULL

    ) AS payment_orders_without_matching_orders,

    (
        SELECT COUNTIF(
            payment_records > unique_payment_sequences
        )

        FROM payments_per_order

    ) AS orders_with_duplicate_payment_sequences

FROM orders_with_payments;




-- =====================================================
-- SECTION 28: ORDERS WITHOUT PAYMENT RECORDS
-- =====================================================
-- PURPOSE:
-- Identify orders without matching payment records
-- and check whether they fall within the main
-- case study reporting period.
--
-- FINDINGS:
-- One delivered order has no payment record.
-- Purchase date: September 15, 2016.
-- This order falls outside the main reporting period.
--
-- ANALYSIS DECISION:
-- Retain the original order record.
-- Document the missing payment information.
-- Do not impute an unknown payment value.
-- =====================================================

SELECT
    o.order_id,

    o.order_status,

    o.order_purchase_timestamp

FROM `cyclistic-493813.olist_business.orders` AS o

LEFT JOIN `cyclistic-493813.olist_business.payments` AS p
    ON o.order_id = p.order_id

WHERE p.order_id IS NULL;



-- =====================================================
-- SECTION 29: REVIEWS DATA VALIDATION
-- =====================================================
-- PURPOSE:
-- Validate review counts, identifiers, review scores,
-- missing values, and review timestamps.
--
-- FINDINGS:
-- Total review records: 99,224.
-- Unique review IDs: 98,410.
-- Unique reviewed orders: 98,673.
-- Missing review IDs: 0.
-- Missing order IDs: 0.
-- Missing review scores: 0.
-- Invalid review scores: 0.
-- Missing review titles: 87,658.
-- Missing review messages: 58,274.
-- Missing review creation dates: 0.
-- Missing review answer dates: 0.
--
-- NOTE:
-- Missing review comments are acceptable because
-- customers can submit ratings without written feedback.
-- =====================================================

SELECT
    COUNT(*) AS total_review_records,

    COUNT(DISTINCT review_id)
        AS unique_review_ids,

    COUNT(DISTINCT order_id)
        AS unique_orders_reviewed,

    COUNTIF(review_id IS NULL)
        AS missing_review_ids,

    COUNTIF(order_id IS NULL)
        AS missing_order_ids,

    COUNTIF(review_score IS NULL)
        AS missing_review_scores,

    COUNTIF(review_score NOT BETWEEN 1 AND 5)
        AS invalid_review_scores,

    COUNTIF(
        review_comment_title IS NULL
        OR TRIM(review_comment_title) = ''
    ) AS missing_review_titles,

    COUNTIF(
        review_comment_message IS NULL
        OR TRIM(review_comment_message) = ''
    ) AS missing_review_messages,

    COUNTIF(review_creation_date IS NULL)
        AS missing_review_creation_dates,

    COUNTIF(review_answer_timestamp IS NULL)
        AS missing_review_answer_dates

FROM `cyclistic-493813.olist_business.reviews`;




-- =====================================================
-- SECTION 30: REVIEWS DUPLICATES AND ORDERS RELATIONSHIP
-- =====================================================
-- PURPOSE:
-- Identify orders with multiple reviews, repeated
-- review identifiers, and unmatched order records.
--
-- FINDINGS:
-- Orders with multiple reviews: 547.
-- Maximum reviews per order: 3.
-- Repeated review IDs: 789.
-- Review IDs linked to multiple orders: 789.
-- Orders without reviews: 768.
-- Review records without matching orders: 0.
--
-- ANALYSIS DECISION:
-- Do not deduplicate reviews using review_id alone.
-- Prepare one review per order before joining with
-- order-level business data.
-- =====================================================

WITH reviews_per_order AS (

    SELECT
        order_id,

        COUNT(*) AS review_records,

        COUNT(DISTINCT review_id)
            AS unique_review_ids

    FROM `cyclistic-493813.olist_business.reviews`

    GROUP BY order_id

),

reviews_per_id AS (

    SELECT
        review_id,

        COUNT(*) AS review_records,

        COUNT(DISTINCT order_id)
            AS unique_order_ids

    FROM `cyclistic-493813.olist_business.reviews`

    GROUP BY review_id

)

SELECT
    (
        SELECT COUNTIF(review_records > 1)
        FROM reviews_per_order
    ) AS orders_with_multiple_reviews,

    (
        SELECT MAX(review_records)
        FROM reviews_per_order
    ) AS maximum_reviews_per_order,

    (
        SELECT COUNTIF(review_records > 1)
        FROM reviews_per_id
    ) AS repeated_review_ids,

    (
        SELECT COUNTIF(unique_order_ids > 1)
        FROM reviews_per_id
    ) AS review_ids_linked_to_multiple_orders,

    (
        SELECT COUNT(*)

        FROM `cyclistic-493813.olist_business.orders` AS o

        LEFT JOIN reviews_per_order AS r
            ON o.order_id = r.order_id

        WHERE r.order_id IS NULL

    ) AS orders_without_reviews,

    (
        SELECT COUNT(*)

        FROM `cyclistic-493813.olist_business.reviews` AS r

        LEFT JOIN `cyclistic-493813.olist_business.orders` AS o
            ON r.order_id = o.order_id

        WHERE o.order_id IS NULL

    ) AS review_records_without_matching_orders;




-- =====================================================
-- SECTION 31: MULTIPLE REVIEW SCORES VALIDATION
-- =====================================================
-- PURPOSE:
-- Investigate orders with multiple review records
-- and identify differences in review scores and IDs.
--
-- FINDINGS:
-- Orders with multiple reviews: 547.
-- Orders with identical review scores: 345.
-- Orders with different review scores: 202.
-- Orders with the same review ID: 0.
-- Orders with different review IDs: 547.
--
-- ANALYSIS DECISION:
-- Use the latest answered review to represent
-- each order in customer satisfaction analysis.
-- Retain all original review records.
-- =====================================================

WITH reviews_per_order AS (

    SELECT
        order_id,

        COUNT(*) AS review_records,

        COUNT(DISTINCT review_id)
            AS unique_review_ids,

        COUNT(DISTINCT review_score)
            AS unique_review_scores

    FROM `cyclistic-493813.olist_business.reviews`

    GROUP BY order_id

    HAVING COUNT(*) > 1

)

SELECT
    COUNT(*) AS orders_with_multiple_reviews,

    COUNTIF(unique_review_scores = 1)
        AS orders_with_same_review_score,

    COUNTIF(unique_review_scores > 1)
        AS orders_with_different_review_scores,

    COUNTIF(unique_review_ids = 1)
        AS orders_with_same_review_id,

    COUNTIF(unique_review_ids > 1)
        AS orders_with_different_review_ids

FROM reviews_per_order;




-- =====================================================
-- SECTION 32: ORDER-LEVEL REVIEWS VALIDATION
-- =====================================================
-- PURPOSE:
-- Validate the prepared reviews_order_level table.
-- Confirm one review per order and valid review scores.
--
-- METHOD:
-- Review records are selected using the latest
-- review_answer_timestamp for each order.
--
-- FINDINGS:
-- Total order-level reviews: 98,673.
-- Unique orders: 98,673.
-- Missing review scores: 0.
-- Invalid review scores: 0.
-- Average review score: 4.09.
--
-- VALIDATION RESULT:
-- The prepared table contains exactly one review
-- per reviewed order, with no missing or invalid scores.
-- =====================================================

SELECT
    COUNT(*) AS total_order_level_reviews,

    COUNT(DISTINCT order_id)
        AS unique_orders,

    COUNTIF(review_score IS NULL)
        AS missing_review_scores,

    COUNTIF(review_score NOT BETWEEN 1 AND 5)
        AS invalid_review_scores,

    ROUND(
        AVG(review_score),
        2
    ) AS average_review_score

FROM `cyclistic-493813.olist_business.reviews_order_level`;




-- =========================================================
-- END OF DATA QUALITY VALIDATION
-- =========================================================
