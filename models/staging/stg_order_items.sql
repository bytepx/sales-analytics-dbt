WITH source AS (

    SELECT *
    FROM {{ source('raw', 'order_items') }}

),

renamed_and_cleaned AS (

    SELECT
        CAST(order_item_id AS VARCHAR) AS order_item_id,
        CAST(order_id AS VARCHAR) AS order_id,
        CAST(product_id AS VARCHAR) AS product_id,
        CAST(quantity AS INTEGER) AS quantity,
	CAST(updated_at AS DATE) AS updated_at,
        CAST(unit_price AS INTEGER) AS unit_price
    FROM source

)

SELECT *
FROM renamed_and_cleaned