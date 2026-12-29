
SELECT
    order_id,
    quantity,
    line_total

FROM {{ ref('int_order_items_enriched') }}

WHERE
    quantity IS NULL
    OR quantity <= 0
    OR line_total IS NULL
    OR line_total < 0
