
-- =====================================================
-- PROJECT: OLIST E-COMMERCE BUSINESS ANALYTICS
-- FILE: 04_product_category_analysis
-- =====================================================
-- PURPOSE:
-- Analyze product category sales performance and
-- identify the categories contributing most to sales.
--
-- DATASET: cyclistic-493813.olist_business
-- TABLES: orders, order_items, products,
--         category_translation
-- CURRENCY: BRL (Brazilian Real)
-- =====================================================


-- =====================================================
-- SECTION 1: PRODUCT CATEGORY SALES PERFORMANCE
-- =====================================================
-- Rank categories by merchandise sales value.
-- Include uncategorized products to preserve totals.
-- =====================================================

WITH delivered_items AS (

    SELECT
        i.order_id,
        i.product_id,
        i.price,

        COALESCE(
            t.product_category_name_english,
            'Uncategorized'
        ) AS category_name

    FROM `cyclistic-493813.olist_business.order_items` AS i

    INNER JOIN `cyclistic-493813.olist_business.orders` AS o
        ON i.order_id = o.order_id

    LEFT JOIN `cyclistic-493813.olist_business.products` AS p
        ON i.product_id = p.product_id

    LEFT JOIN `cyclistic-493813.olist_business.category_translation` AS t
        ON p.product_category_name = t.product_category_name

    WHERE o.order_status = 'delivered'

),

category_performance AS (

    SELECT
        category_name,

        COUNT(*) AS items_sold,

        COUNT(DISTINCT order_id) AS total_orders,

        COUNT(DISTINCT product_id) AS unique_products,

        SUM(price) AS merchandise_value,

        AVG(price) AS average_item_price

    FROM delivered_items

    GROUP BY category_name

)

SELECT
    category_name,

    items_sold,

    total_orders,

    unique_products,

    ROUND(merchandise_value, 2)
        AS total_merchandise_value,

    ROUND(average_item_price, 2)
        AS average_item_price,

    ROUND(
        SAFE_DIVIDE(
            merchandise_value,
            SUM(merchandise_value) OVER ()
        ) * 100,
        2
    ) AS sales_share_pct

FROM category_performance

ORDER BY total_merchandise_value DESC;



-- =====================================================
-- SECTION 2: PRODUCT CATEGORY SALES CONCENTRATION
-- =====================================================
-- Analyze sales contribution of the top 5,
-- next 5, and remaining product categories.
-- =====================================================

WITH category_sales AS (

    SELECT
        COALESCE(
            t.product_category_name_english,
            'Uncategorized'
        ) AS category_name,

        SUM(i.price) AS merchandise_value

    FROM `cyclistic-493813.olist_business.order_items` AS i

    INNER JOIN `cyclistic-493813.olist_business.orders` AS o
        ON i.order_id = o.order_id

    LEFT JOIN `cyclistic-493813.olist_business.products` AS p
        ON i.product_id = p.product_id

    LEFT JOIN `cyclistic-493813.olist_business.category_translation` AS t
        ON p.product_category_name = t.product_category_name

    WHERE o.order_status = 'delivered'

    GROUP BY category_name

),

ranked_categories AS (

    SELECT
        category_name,
        merchandise_value,

        ROW_NUMBER() OVER (
            ORDER BY merchandise_value DESC, category_name
        ) AS category_rank

    FROM category_sales

),

grouped_categories AS (

    SELECT
        merchandise_value,

        CASE
            WHEN category_rank <= 5 THEN 'Top 5'
            WHEN category_rank <= 10 THEN 'Next 5'
            ELSE 'Remaining'
        END AS category_group,

        CASE
            WHEN category_rank <= 5 THEN 1
            WHEN category_rank <= 10 THEN 2
            ELSE 3
        END AS sort_order

    FROM ranked_categories

),

group_totals AS (

    SELECT
        category_group,
        sort_order,

        COUNT(*) AS total_categories,

        SUM(merchandise_value) AS group_sales

    FROM grouped_categories

    GROUP BY category_group, sort_order

)

SELECT
    category_group,

    total_categories,

    ROUND(group_sales, 2)
        AS total_merchandise_value,

    ROUND(
        SAFE_DIVIDE(
            group_sales,
            SUM(group_sales) OVER ()
        ) * 100,
        2
    ) AS sales_share_pct

FROM group_totals

ORDER BY sort_order;



-- =====================================================
-- END OF PRODUCT CATEGORY ANALYSIS
-- =====================================================
