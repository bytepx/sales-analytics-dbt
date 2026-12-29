WITH order_items AS (

    SELECT *
    FROM {{ ref('stg_order_items') }}

),

products AS (

    SELECT *
    FROM {{ ref('stg_product') }}

),

enriched AS (

    SELECT
        oi.order_item_id,
        oi.order_id,
        oi.product_id,
        p.product_name,
        p.category,
        oi.quantity,
        oi.unit_price,
	oi.updated_at AS items_updated_at,
        oi.quantity * oi.unit_price AS line_total

    FROM order_items oi

    LEFT JOIN products p
        ON oi.product_id = p.product_id

)

SELECT *
FROM enriched