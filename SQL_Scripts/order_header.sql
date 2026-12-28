-- 1A. Copy raw data into a temporary working table
SELECT *
INTO #orders_work
FROM stg.orders_header;

-- 1B. Remove exact duplicate order_ids (keeps 139,200 rows)
WITH CTE_Dup AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY LTRIM(RTRIM(order_id)) ORDER BY (SELECT NULL)) AS rn
    FROM #orders_work
)
DELETE FROM CTE_Dup
WHERE rn > 1;

UPDATE #orders_work
SET
    order_id = LTRIM(RTRIM(order_id)),

    customer_id = CASE
        WHEN NULLIF(LTRIM(RTRIM(customer_id)), '') IS NULL THEN 'UNKNOWN'
        ELSE LTRIM(RTRIM(customer_id))
    END,

    store_id = CASE
        WHEN NULLIF(LTRIM(RTRIM(store_id)), '') IS NULL THEN 'UNKNOWN'
        ELSE LTRIM(RTRIM(store_id))
    END,

    promo_id = CASE
        WHEN NULLIF(LTRIM(RTRIM(promo_id)), '') IS NULL THEN 'NO_PROMO'
        ELSE LTRIM(RTRIM(promo_id))
    END;

SELECT TOP 100 *
FROM #orders_work;


UPDATE #orders_work
SET
    sales_channel = CASE UPPER(LTRIM(RTRIM(ISNULL(sales_channel, ''))))
        WHEN ''             THEN 'Unknown'
        WHEN 'WEB'          THEN 'Online Web'
        WHEN 'ONLINE WEB'   THEN 'Online Web'
        WHEN 'APP'          THEN 'Mobile App'
        WHEN 'MOBILE APP'   THEN 'Mobile App'
        WHEN 'POS'          THEN 'In-Store POS'
        WHEN 'IN-STORE POS' THEN 'In-Store POS'
        WHEN 'MARKETPLACE'  THEN 'Marketplace'
        WHEN 'CALL CENTER'  THEN 'Call Center'
        ELSE LTRIM(RTRIM(sales_channel))
    END,

    order_status = CASE UPPER(LTRIM(RTRIM(ISNULL(order_status, ''))))
        WHEN ''           THEN 'Unknown'
        WHEN 'COMPLETED'  THEN 'Completed'
        WHEN 'DELIVERED'  THEN 'Delivered'
        WHEN 'PENDING'    THEN 'Pending'
        WHEN 'PROCESSING' THEN 'Processing'
        WHEN 'CANCELLED'  THEN 'Cancelled'
        WHEN 'RETURNED'   THEN 'Returned'
        ELSE LTRIM(RTRIM(order_status))
    END;

    UPDATE #orders_work
SET shipping_fee = CAST(
    ABS(
        TRY_CAST(
            NULLIF(
                LTRIM(RTRIM(
                    REPLACE(
                        REPLACE(
                            REPLACE(
                                REPLACE(ISNULL(shipping_fee, ''), N'₹', ''),
                            'INR', ''),
                        'NaN', ''),
                    'TBD', '')
                )),
            '') AS DECIMAL(10, 2)
        )
    ) AS NVARCHAR(100)
);

UPDATE #orders_work
SET order_timestamp = CONVERT(VARCHAR(10),
    CASE
        WHEN NULLIF(LTRIM(RTRIM(order_timestamp)), '') IS NULL
             OR LTRIM(RTRIM(order_timestamp)) = 'Invalid Date' THEN NULL
        -- YYYY-MM-DD
        WHEN LTRIM(RTRIM(order_timestamp)) LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
            THEN TRY_CONVERT(DATE, LTRIM(RTRIM(order_timestamp)), 23)
        -- YYYY/MM/DD HH:MM:SS
        WHEN LTRIM(RTRIM(order_timestamp)) LIKE '[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]%'
            THEN TRY_CONVERT(DATE, LEFT(LTRIM(RTRIM(order_timestamp)), 10), 111)
        -- MM-DD-YYYY
        WHEN LTRIM(RTRIM(order_timestamp)) LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]'
            THEN TRY_CONVERT(DATE, LTRIM(RTRIM(order_timestamp)), 110)
        -- DD/MM/YYYY
        WHEN LTRIM(RTRIM(order_timestamp)) LIKE '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]'
            THEN TRY_CONVERT(DATE, LTRIM(RTRIM(order_timestamp)), 103)
        -- DD-Mon-YYYY
        WHEN LTRIM(RTRIM(order_timestamp)) LIKE '[0-9][0-9]-[A-Za-z][A-Za-z][A-Za-z]-[0-9][0-9][0-9][0-9]'
            THEN TRY_CONVERT(DATE, LTRIM(RTRIM(order_timestamp)), 106)
        ELSE NULL
    END,
23);

SELECT TOP 100 *
FROM #orders_work;

DROP TABLE IF EXISTS prod.orders_header;
GO

CREATE TABLE prod.orders_header (
    order_id        VARCHAR(50)     NOT NULL PRIMARY KEY,
    customer_id     VARCHAR(50)     NOT NULL,
    store_id        VARCHAR(50)     NOT NULL,
    order_date      DATE            NULL,
    sales_channel   VARCHAR(50)     NOT NULL,
    order_status    VARCHAR(50)     NOT NULL,
    promo_id        VARCHAR(50)     NOT NULL,
    shipping_fee    DECIMAL(10, 2)  NULL
);
GO

INSERT INTO prod.orders_header (
    order_id,
    customer_id,
    store_id,
    order_date,
    sales_channel,
    order_status,
    promo_id,
    shipping_fee
)
SELECT
    order_id,
    customer_id,
    store_id,
    CAST(order_timestamp AS DATE),
    sales_channel,
    order_status,
    promo_id,
    CAST(shipping_fee AS DECIMAL(10, 2))
FROM #orders_work;

-- Drop the temporary working table
DROP TABLE #orders_work;

Select Top 100 *
from prod.orders_header