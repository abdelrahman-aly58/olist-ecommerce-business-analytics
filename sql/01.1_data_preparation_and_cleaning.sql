
-- =====================================================
-- PROJECT: OLIST E-COMMERCE BUSINESS ANALYTICS
-- FILE: 01.1_data_preparation_and_cleaning
-- =====================================================
-- PURPOSE:
-- Document data cleaning, transformations, and
-- modifications made to the original dataset.
--
-- DATASET: cyclistic-493813.olist_business
-- =====================================================



-- =====================================================
-- SECTION 1: ADD MISSING CATEGORY TRANSLATIONS
-- =====================================================
-- TABLE MODIFIED: category_translation
--
-- PURPOSE:
-- Add two English category translations missing
-- from the original Olist dataset.
--
-- MODIFICATIONS:
-- pc_gamer -> gaming_pcs
-- portateis_cozinha_e_preparadores_de_alimentos
--   -> portable_kitchen_food_preparation_appliances
--
-- METHOD:
-- Use MERGE to insert only missing categories,
-- preventing duplicate category names.
-- =====================================================


MERGE `cyclistic-493813.olist_business.category_translation` AS t

USING (
    SELECT
        'pc_gamer' AS product_category_name,
        'gaming_pcs' AS product_category_name_english

    UNION ALL

    SELECT
        'portateis_cozinha_e_preparadores_de_alimentos',
        'portable_kitchen_food_preparation_appliances'
) AS s

ON t.product_category_name = s.product_category_name

WHEN NOT MATCHED THEN
    INSERT (
        product_category_name,
        product_category_name_english
    )
    VALUES (
        s.product_category_name,
        s.product_category_name_english
    );



-- =====================================================
-- SECTION 2: GEOLOCATION DATA CLEANING
-- =====================================================
-- SOURCE TABLE: geolocation
-- TABLE CREATED: geolocation_cleaned
--
-- PURPOSE:
-- Create one representative geographic location
-- per ZIP-code prefix for safe joins.
--
-- MODIFICATIONS:
-- 1. Exclude coordinates outside approximate
--    geographic boundaries for Brazil.
-- 2. Calculate approximate median coordinates
--    for each ZIP-code prefix.
-- 3. Preserve the original geolocation table.
--
-- METHOD:
-- Use CREATE OR REPLACE TABLE with a CTE and
-- APPROX_QUANTILES to create a geographic lookup.
--
-- RESULTS:
-- Original records: 1,000,163.
-- Excluded records: 29.
-- Retained records: 1,000,134.
-- Cleaned ZIP-code prefixes: 19,011.
--
-- NOTE:
-- Representative coordinates are approximate
-- and do not identify exact physical addresses.
-- =====================================================

CREATE OR REPLACE TABLE
    `cyclistic-493813.olist_business.geolocation_cleaned`
AS

WITH valid_coordinates AS (

    SELECT
        geolocation_zip_code_prefix,
        geolocation_lat,
        geolocation_lng

    FROM `cyclistic-493813.olist_business.geolocation`

    WHERE geolocation_lat BETWEEN -35 AND 6
      AND geolocation_lng BETWEEN -75 AND -30

)

SELECT
    geolocation_zip_code_prefix AS zip_code_prefix,

    APPROX_QUANTILES(
        geolocation_lat, 100
    )[OFFSET(50)] AS latitude,

    APPROX_QUANTILES(
        geolocation_lng, 100
    )[OFFSET(50)] AS longitude,

    COUNT(*) AS records_used

FROM valid_coordinates

GROUP BY zip_code_prefix;



-- =====================================================
-- SECTION 3: ORDER-LEVEL REVIEWS PREPARATION
-- =====================================================
-- PURPOSE:
-- Create one review record per order to prevent
-- duplicate counting during customer satisfaction analysis.
--
-- METHOD:
-- Select the latest answered review for each order
-- based on review_answer_timestamp.
-- Use review_creation_date and review_id as
-- additional criteria to resolve timestamp ties.
--
-- FINDINGS:
-- Original review records: 99,224.
-- Unique reviewed orders: 98,673.
-- Orders with multiple reviews: 547.
-- Orders with different review scores: 202.
--
-- ANALYSIS DECISION:
-- Use the latest answered review per order as the
-- primary customer satisfaction measure.
-- Preserve the original reviews table unchanged.
--
-- LIMITATION:
-- The latest review represents the most recently
-- recorded response, not necessarily the most
-- accurate or representative customer opinion.
-- =====================================================

CREATE OR REPLACE TABLE
    `cyclistic-493813.olist_business.reviews_order_level` AS

SELECT
    order_id,

    review_id,

    review_score,

    review_creation_date,

    review_answer_timestamp

FROM `cyclistic-493813.olist_business.reviews`

QUALIFY ROW_NUMBER() OVER (

    PARTITION BY order_id

    ORDER BY
        review_answer_timestamp DESC,
        review_creation_date DESC,
        review_id DESC

) = 1;



-- =====================================================
-- END OF DATA PREPARATION AND CLEANING
-- =====================================================
