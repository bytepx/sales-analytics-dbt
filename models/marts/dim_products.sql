
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='product_id',
        on_schema_change='sync_all_columns'
    )
}}

WITH products AS (

    SELECT *
    FROM {{ ref('stg_product') }}

),

{% if is_incremental() %}

changed_products AS (

    SELECT p.product_id
    FROM products p

    LEFT JOIN {{ this }} d
        ON p.product_id = d.product_id

    WHERE d.product_id IS NULL
       OR p.updated_at > COALESCE(
            d.product_updated_at,
            '1900-01-01'::timestamp
       )

),

{% else %}

changed_products AS (

    SELECT product_id
    FROM products

),

{% endif %}

final AS (

    SELECT
        p.product_id,
        p.product_name,
        p.category,
        p.price AS current_listed_price,
        p.updated_at AS product_updated_at,
	GREATEST(
    		p.updated_at
	) AS last_updated_at

    FROM products p

    INNER JOIN changed_products ch
        ON p.product_id = ch.product_id

)

SELECT *
FROM final
