WITH source AS (

    SELECT *
    FROM {{ source('raw', 'customers') }}

),

renamed_and_cleaned AS (

    SELECT
        CAST(customer_id AS VARCHAR) AS customer_id,
        LOWER(TRIM(customer_name)) AS customer_name,
        LOWER(TRIM(email)) AS email,
	CAST(updated_at AS TIMESTAMP) AS updated_at,
        TRIM(city) AS city
        
    FROM source

)

SELECT *
FROM renamed_and_cleaned