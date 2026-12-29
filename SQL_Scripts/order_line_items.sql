-- Copy raw data into a temporary working table
SELECT *
INTO #line_items_work
FROM stg.order_line_items;

-- Remove 1,500 duplicate line_item_ids
WITH CTE_Dup AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY LTRIM(RTRIM(line_item_id)) ORDER BY (SELECT NULL)) AS rn
    FROM #line_items_work
)
DELETE FROM CTE_Dup
WHERE rn > 1;

UPDATE #line_items_work
SET quantity = CASE
    WHEN NULLIF(LTRIM(RTRIM(quantity)), '') IS NULL THEN '1'
    WHEN TRY_CAST(LTRIM(RTRIM(quantity)) AS INT) <= 0 THEN '1'
    ELSE LTRIM(RTRIM(quantity))
END;

select top 100 *
from #line_items_work

UPDATE #line_items_work
SET
    unit_selling_price = CAST(
        ABS(TRY_CAST(NULLIF(LTRIM(RTRIM(
            REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ISNULL(unit_selling_price, ''), N'₹', ''), 'INR', ''), ',', ''), 'NaN', ''), 'TBD', '')
        )), '') AS DECIMAL(18, 2))) AS NVARCHAR(100)),

    discount_amount = CAST(
        ABS(TRY_CAST(NULLIF(LTRIM(RTRIM(
            REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ISNULL(discount_amount, ''), N'₹', ''), 'INR', ''), ',', ''), 'NaN', ''), 'TBD', '')
        )), '') AS DECIMAL(18, 2))) AS NVARCHAR(100)),

    line_net_amount = CAST(
        ABS(TRY_CAST(NULLIF(LTRIM(RTRIM(
            REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ISNULL(line_net_amount, ''), N'₹', ''), 'INR', ''), ',', ''), 'NaN', ''), 'TBD', '')
        )), '') AS DECIMAL(18, 2))) AS NVARCHAR(100));

UPDATE #line_items_work
SET tax_rate_pct = CAST(
    ABS(TRY_CAST(NULLIF(LTRIM(RTRIM(
        REPLACE(ISNULL(tax_rate_pct, ''), '%', '')
    )), '') AS DECIMAL(5, 2))) AS NVARCHAR(100));


    DROP TABLE IF EXISTS prod.order_line_items;
GO

CREATE TABLE prod.order_line_items (
    line_item_id        VARCHAR(30)     NOT NULL PRIMARY KEY,
    order_id            VARCHAR(30)     NOT NULL,
    product_id          VARCHAR(30)     NOT NULL,
    quantity            INT             NOT NULL,
    unit_selling_price  DECIMAL(18, 2)  NULL,
    discount_amount     DECIMAL(18, 2)  NULL,
    line_net_amount     DECIMAL(18, 2)  NULL,
    tax_rate_pct        DECIMAL(5, 2)   NULL
);
GO

INSERT INTO prod.order_line_items (
    line_item_id,
    order_id,
    product_id,
    quantity,
    unit_selling_price,
    discount_amount,
    line_net_amount,
    tax_rate_pct
)
SELECT
    LTRIM(RTRIM(line_item_id)),
    LTRIM(RTRIM(order_id)),
    LTRIM(RTRIM(product_id)),
    TRY_CAST(quantity AS INT),
    TRY_CAST(unit_selling_price AS DECIMAL(18, 2)),
    TRY_CAST(discount_amount AS DECIMAL(18, 2)),
    TRY_CAST(line_net_amount AS DECIMAL(18, 2)),
    TRY_CAST(tax_rate_pct AS DECIMAL(5, 2))
FROM #line_items_work;

-- Drop temporary working table
DROP TABLE #line_items_work;

select top 100 *
from prod.order_line_items