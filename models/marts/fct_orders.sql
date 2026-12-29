
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='order_id',
        on_schema_change='sync_all_columns'
    )
}}

WITH orders AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

),

order_items AS (

    SELECT *
    FROM {{ ref('int_order_items_enriched') }}

),

order_payments AS (

    SELECT *
    FROM {{ ref('int_order_payments') }}

),

-- Identify orders changed in any upstream dataset
{% if is_incremental() %}

changed_order_ids AS (

    -- Changes in orders
    SELECT o.order_id
    FROM orders o

    LEFT JOIN {{ this }} f
        ON o.order_id = f.order_id

    WHERE f.order_id IS NULL
       OR o.updated_at > COALESCE(
            f.orders_updated_at,
            '1900-01-01'::timestamp
       )

    UNION

    -- Changes in order items
    SELECT oi.order_id
    FROM order_items oi

    LEFT JOIN {{ this }} f
        ON oi.order_id = f.order_id

    WHERE f.order_id IS NULL
       OR oi.items_updated_at > COALESCE(
            f.items_updated_at,
            '1900-01-01'::timestamp
       )

    UNION

    -- Changes in payments
    SELECT op.order_id
    FROM order_payments op

    LEFT JOIN {{ this }} f
        ON op.order_id = f.order_id

    WHERE f.order_id IS NULL
       OR op.payment_updated_at > COALESCE(
            f.payment_updated_at,
            '1900-01-01'::timestamp
       )

),

{% else %}

changed_order_ids AS (

    SELECT order_id
    FROM orders

),

{% endif %}

item_summary AS (

    SELECT
        oi.order_id,
        SUM(oi.quantity) AS total_item_quantity,
        SUM(oi.line_total) AS order_item_value,
        MAX(oi.items_updated_at) AS items_updated_at

    FROM order_items oi

    INNER JOIN changed_order_ids c
        ON oi.order_id = c.order_id

    GROUP BY oi.order_id

),

payment_summary AS (

    SELECT
        op.order_id,

        SUM(op.payment_amount) AS payment_amount,

        SUM(
            CASE
                WHEN op.payment_status = 'success'
                THEN op.payment_amount
                ELSE 0
            END
        ) AS successful_payment_amount,

        COUNT(
            CASE
                WHEN op.payment_status = 'success'
                THEN 1
            END
        ) AS successful_payment_count,

        STRING_AGG(
            DISTINCT op.payment_status,
            ', '
            ORDER BY op.payment_status
        ) AS payment_status,

        MAX(op.payment_updated_at) AS payment_updated_at

    FROM order_payments op

    INNER JOIN changed_order_ids c
        ON op.order_id = c.order_id

    GROUP BY op.order_id

),

final AS (

    SELECT
        o.order_id,
        o.customer_id,
        o.order_date,
        o.order_status,

        COALESCE(i.total_item_quantity, 0) AS total_item_quantity,
        COALESCE(i.order_item_value, 0) AS order_item_value,

        COALESCE(p.payment_amount, 0) AS payment_amount,
        COALESCE(p.successful_payment_amount, 0)
            AS successful_payment_amount,

        COALESCE(p.successful_payment_count, 0)
            AS successful_payment_count,

        p.payment_status,

        o.updated_at AS orders_updated_at,
        i.items_updated_at,
        p.payment_updated_at,

        GREATEST(
            o.updated_at,
            i.items_updated_at,
            p.payment_updated_at
        ) AS last_updated_at

    FROM orders o

    INNER JOIN changed_order_ids c
        ON o.order_id = c.order_id

    LEFT JOIN item_summary i
        ON o.order_id = i.order_id

    LEFT JOIN payment_summary p
        ON o.order_id = p.order_id

)

SELECT *
FROM final
