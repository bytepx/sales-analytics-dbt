WITH source AS (

    SELECT *
    FROM {{ source('raw', 'products') }}

),

renamed_and_cleaned AS (

    SELECT
        CAST(product_id AS VARCHAR) AS product_id,
        LOWER(TRIM(product_name)) AS product_name,
        LOWER(TRIM(category)) AS category,
	CAST(updated_at AS TIMESTAMP) AS updated_at,
        CAST(price AS DECIMAL(10,2)) AS price

    FROM source

)

SELECT *
FROM renamed_and_cleaned