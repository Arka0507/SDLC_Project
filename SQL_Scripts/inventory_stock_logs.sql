DROP TABLE IF EXISTS stg.inventory_stock_logs_clean;
GO

SELECT *
INTO stg.inventory_stock_logs_clean
FROM stg.inventory_stock_logs;
GO

UPDATE stg.inventory_stock_logs_clean
SET log_id     = LTRIM(RTRIM(log_id)),
    product_id = LTRIM(RTRIM(product_id));
GO

UPDATE stg.inventory_stock_logs_clean
SET snapshot_date = CONVERT(VARCHAR(10),
    COALESCE(
        TRY_CONVERT(DATE, LTRIM(RTRIM(snapshot_date)), 23),            -- YYYY-MM-DD
        TRY_CONVERT(DATE, LTRIM(RTRIM(snapshot_date)), 110),           -- MM-DD-YYYY
        TRY_CONVERT(DATE, LTRIM(RTRIM(snapshot_date)), 103),           -- DD/MM/YYYY
        TRY_CONVERT(DATE, LTRIM(RTRIM(snapshot_date)), 106),           -- DD-Mon-YYYY
        TRY_CONVERT(DATE, LEFT(LTRIM(RTRIM(snapshot_date)), 10), 111)  -- YYYY/MM/DD HH:MM:SS
    ), 23);
GO

select * from stg.inventory_stock_logs_clean
go

use RetailAnalyticsDB
go

UPDATE stg.inventory_stock_logs_clean
SET store_id = CASE
    WHEN NULLIF(LTRIM(RTRIM(store_id)), '') IS NULL
      OR UPPER(LTRIM(RTRIM(store_id))) = 'STR-UNKNOWN'
    THEN 'UNKNOWN'
    ELSE LTRIM(RTRIM(store_id))
END;
GO

UPDATE stg.inventory_stock_logs_clean
SET stock_on_hand = CASE
    WHEN TRY_CAST(LTRIM(RTRIM(stock_on_hand)) AS INT) BETWEEN 0 AND 10000
    THEN LTRIM(RTRIM(stock_on_hand))
    ELSE NULL
END;
GO

UPDATE stg.inventory_stock_logs_clean
SET reorder_level = CASE
    WHEN TRY_CAST(LTRIM(RTRIM(reorder_level)) AS INT) > 0
    THEN LTRIM(RTRIM(reorder_level))
    ELSE NULL
END;
GO

UPDATE stg.inventory_stock_logs_clean
SET warehouse_aisle = CASE
    WHEN NULLIF(LTRIM(RTRIM(warehouse_aisle)), '') IS NULL
      OR UPPER(LTRIM(RTRIM(warehouse_aisle))) = 'TBD'
    THEN 'UNKNOWN'
    ELSE LTRIM(RTRIM(warehouse_aisle))
END;
GO

DROP TABLE IF EXISTS prod.inventory_stock_logs;
GO

CREATE TABLE prod.inventory_stock_logs (
    log_id          VARCHAR(30) PRIMARY KEY,
    snapshot_date   DATE,
    store_id        VARCHAR(20),
    product_id      VARCHAR(20),
    stock_on_hand   INT,
    reorder_level   INT,
    warehouse_aisle VARCHAR(20)
);
GO

INSERT INTO prod.inventory_stock_logs
SELECT
    log_id,
    TRY_CAST(snapshot_date AS DATE),
    store_id,
    product_id,
    TRY_CAST(stock_on_hand AS INT),
    TRY_CAST(reorder_level AS INT),
    warehouse_aisle
FROM stg.inventory_stock_logs_clean;
GO

select * from prod.inventory_stock_logs
go