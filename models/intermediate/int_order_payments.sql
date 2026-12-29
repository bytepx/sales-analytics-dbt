WITH orders AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

),

payments AS (

    SELECT *
    FROM {{ ref('stg_payments') }}

),

order_payments AS (

    SELECT
        o.order_id,
        o.customer_id,
        o.order_date,
        o.order_status,
        p.payment_id,
        p.amount AS payment_amount,
        p.payment_status,
	p.updated_at AS payment_updated_at,
        p.payment_date

    FROM orders o

    LEFT JOIN payments p
        ON o.order_id = p.order_id

)

SELECT *
FROM order_payments