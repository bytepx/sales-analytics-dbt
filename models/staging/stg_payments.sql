WITH source AS (

    SELECT *
    FROM {{ source('raw', 'payments') }}

),

renamed_and_cleaned AS (

    SELECT
        CAST(payment_id AS VARCHAR) AS payment_id,
        CAST(order_id AS VARCHAR) AS order_id,
        CAST(amount AS DECIMAL(10,2)) AS amount,
        LOWER(TRIM(payment_status)) AS payment_status,
	CAST(updated_at AS DATE) AS updated_at,
        CAST(payment_date AS DATE) AS payment_date
    FROM source

)

SELECT *
FROM renamed_and_cleaned