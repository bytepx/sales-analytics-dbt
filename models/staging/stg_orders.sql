
WITH source AS (

    SELECT *
    FROM {{ source('raw', 'orders') }}

),

renamed_and_cleaned AS (

    SELECT
        CAST(order_id AS VARCHAR) AS order_id,
        CAST(customer_id AS VARCHAR) AS customer_id,
        CAST(order_date AS DATE) AS order_date,
        CAST(updated_at AS TIMESTAMP) AS updated_at,
        LOWER(TRIM(order_status)) AS order_status

    FROM source

),

deduplicated AS (

    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY updated_at DESC
        ) AS row_num
    FROM renamed_and_cleaned

)

SELECT
    order_id,
    customer_id,
    order_date,
    updated_at,
    order_status
FROM deduplicated
WHERE row_num = 1
