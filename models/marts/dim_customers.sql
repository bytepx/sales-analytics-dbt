
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='customer_id',
        on_schema_change='sync_all_columns'
    )
}}

WITH customers AS (

    SELECT *
    FROM {{ ref('stg_customers') }}

),

customer_orders AS (

    SELECT *
    FROM {{ ref('int_customer_orders') }}

),

customer_payment_metrics AS (

    SELECT
        customer_id,

        SUM(successful_payment_amount)
            AS total_successful_payment_amount,

        ROUND(
            SUM(successful_payment_amount)
            / NULLIF(SUM(successful_payment_count), 0),
            2
        ) AS average_successful_payment_amount,

        MAX(order_date) AS last_order_date,

        MAX(orders_updated_at) AS orders_updated_at,
        MAX(items_updated_at) AS items_updated_at,
        MAX(payment_updated_at) AS payment_updated_at,
        MAX(last_updated_at) AS last_updated_at

    FROM {{ ref('fct_orders') }}
    GROUP BY customer_id

),

{% if is_incremental() %}

changed_customers AS (

    SELECT p.customer_id
    FROM customer_payment_metrics p
    LEFT JOIN {{ this }} d
        ON p.customer_id = d.customer_id
    WHERE d.customer_id IS NULL
       OR p.last_updated_at > COALESCE(
            d.last_updated_at,
            '1900-01-01'::timestamp
       )

    UNION

    SELECT o.customer_id
    FROM customer_orders o
    LEFT JOIN {{ this }} d
        ON o.customer_id = d.customer_id
    WHERE d.customer_id IS NULL
       OR o.orders_updated_at > COALESCE(
            d.orders_updated_at,
            '1900-01-01'::timestamp
       )

    UNION

    SELECT c.customer_id
    FROM customers c
    LEFT JOIN {{ this }} d
        ON c.customer_id = d.customer_id
    WHERE d.customer_id IS NULL
       OR c.updated_at > COALESCE(
            d.customer_updated_at,
            '1900-01-01'::timestamp
       )

),

{% else %}

changed_customers AS (

    SELECT customer_id
    FROM customers

),

{% endif %}

final AS (

    SELECT
        c.customer_id,
        c.customer_name,
        c.email,
        c.city,
	c.updated_at AS customer_updated_at,

        COALESCE(o.total_orders, 0) AS total_orders,
        COALESCE(o.delivered_orders, 0) AS delivered_orders,
        COALESCE(o.pending_orders, 0) AS pending_orders,
        COALESCE(o.cancelled_orders, 0) AS cancelled_orders,

        COALESCE(
            p.total_successful_payment_amount, 0
        ) AS total_successful_payment_amount,

        COALESCE(
            p.average_successful_payment_amount, 0
        ) AS average_successful_payment_amount,

        p.last_order_date,

        p.orders_updated_at,
        p.items_updated_at,
        p.payment_updated_at,
        GREATEST(
    		c.updated_at,
    		o.orders_updated_at,
    		p.items_updated_at,
    		p.payment_updated_at
	) AS last_updated_at

    FROM customers c

    LEFT JOIN customer_orders o
        ON c.customer_id = o.customer_id

    LEFT JOIN customer_payment_metrics p
        ON c.customer_id = p.customer_id

    INNER JOIN changed_customers ch
        ON c.customer_id = ch.customer_id

)

SELECT *
FROM final
