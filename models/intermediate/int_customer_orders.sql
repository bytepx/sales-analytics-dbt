WITH orders AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

),

customer_order_summary AS (

    SELECT
        customer_id,

        COUNT(order_id) AS total_orders,

        SUM(
            CASE
                WHEN LOWER(TRIM(order_status)) = 'delivered'
                THEN 1 ELSE 0
            END
        ) AS delivered_orders,

        SUM(
            CASE
                WHEN LOWER(TRIM(order_status)) = 'pending'
                THEN 1 ELSE 0
            END
        ) AS pending_orders,

        SUM(
            CASE
                WHEN LOWER(TRIM(order_status)) = 'cancelled'
                THEN 1 ELSE 0
            END
        ) AS cancelled_orders,
	MAX(updated_at) AS orders_updated_at

    FROM orders
    GROUP BY customer_id

)

SELECT *
FROM customer_order_summary