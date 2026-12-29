/* STEP 0: Database and schemas */
IF DB_ID('RetailAnalyticsDB') IS NULL CREATE DATABASE RetailAnalyticsDB;
GO
USE RetailAnalyticsDB;
GO
IF SCHEMA_ID('stg')  IS NULL EXEC('CREATE SCHEMA stg');
IF SCHEMA_ID('prod') IS NULL EXEC('CREATE SCHEMA prod');
GO

/* STEP 1: Staging table (all text, so no row fails). NVARCHAR keeps the rupee sign */

DROP TABLE IF EXISTS stg.order_line_items;

CREATE TABLE stg.order_line_items (
    line_item_id       NVARCHAR(100),
    order_id           NVARCHAR(100),
    product_id         NVARCHAR(100),
    quantity           NVARCHAR(100),
    unit_selling_price NVARCHAR(100),
    discount_amount    NVARCHAR(100),
    line_net_amount    NVARCHAR(100),
    tax_rate_pct       NVARCHAR(100)
);
GO

/*STEP 2:Import CSV (change the path). The file must be on the SQL Server machine */

SELECT COUNT(*) AS stg_rows FROM stg.order_line_items;   
GO

/* STEP 3: Production table */

DROP TABLE IF EXISTS prod.order_line_items;

CREATE TABLE prod.order_line_items (
    line_item_id        VARCHAR(30)   NOT NULL PRIMARY KEY,
    order_id            VARCHAR(30)   NOT NULL,
    product_id          VARCHAR(30)   NOT NULL,
    quantity            INT           NOT NULL,
    unit_selling_price  DECIMAL(12,2) NULL,
    discount_amount     DECIMAL(12,2) NULL,   
    line_net_amount     DECIMAL(12,2) NULL,   
    tax_rate_pct        DECIMAL(5,2)  NULL,
    is_qty_fixed        BIT           NOT NULL,
    is_net_recalculated BIT           NOT NULL
);
GO


/** STEP 4: trim text, remove currency symbols, convert types, make negatives positive */

SELECT
    LTRIM(RTRIM(s.line_item_id)) AS line_item_id,
    LTRIM(RTRIM(s.order_id))     AS order_id,
    LTRIM(RTRIM(s.product_id))   AS product_id,
    TRY_CAST(NULLIF(LTRIM(RTRIM(s.quantity)), '') AS INT) AS raw_qty,
    ABS(TRY_CAST(NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(s.unit_selling_price, NCHAR(8377), ''), 'INR', ''), ',', ''))), '') AS DECIMAL(12,2))) AS price,
    ABS(TRY_CAST(NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(s.discount_amount,    NCHAR(8377), ''), 'INR', ''), ',', ''))), '') AS DECIMAL(12,2))) AS disc,
    ABS(TRY_CAST(NULLIF(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(s.line_net_amount,    NCHAR(8377), ''), 'INR', ''), ',', ''))), '') AS DECIMAL(12,2))) AS net,
    ABS(TRY_CAST(NULLIF(LTRIM(RTRIM(REPLACE(s.tax_rate_pct, '%', ''))), '') AS DECIMAL(5,2))) AS tax
INTO #w
FROM stg.order_line_items AS s;


/* STEP 5: remove duplicates */

WITH d AS (
    SELECT ROW_NUMBER() OVER (PARTITION BY line_item_id ORDER BY (SELECT NULL)) AS rn FROM #w
)
DELETE FROM d WHERE rn > 1;

/** STEP 6: quantity blank / 0 / negative becomes 1 */

ALTER TABLE #w ADD qty INT, qty_fixed BIT, net_fixed BIT;

EXEC('UPDATE #w SET
        qty       = CASE WHEN raw_qty > 0 THEN raw_qty ELSE 1 END,
        qty_fixed = CASE WHEN raw_qty > 0 THEN 0 ELSE 1 END,
        net_fixed = 0;');

/* STEP 7: fill a missing price or discount from the other columns.
  In rows with a bad quantity, the file has net = price */

EXEC('UPDATE #w SET price = CASE WHEN qty_fixed = 1 THEN net ELSE net / qty + disc END
      WHERE price IS NULL AND net IS NOT NULL AND (qty_fixed = 1 OR disc IS NOT NULL);

      UPDATE #w SET disc = price - net / qty
      WHERE disc IS NULL AND price - net / qty BETWEEN 0 AND price;');

/** STEP 8: recalculate missing or mismatched net amount */

EXEC('UPDATE #w SET net = qty * (price - disc), net_fixed = 1
      WHERE price IS NOT NULL AND disc IS NOT NULL
        AND (net IS NULL OR ABS(net - qty * (price - disc)) > 1);');



/*STEP 9: load into prod */

EXEC('INSERT INTO prod.order_line_items
      SELECT line_item_id, order_id, product_id, qty, price, disc, net, tax, qty_fixed, net_fixed
      FROM #w;');
DROP TABLE #w;
GO

/* STEP 10: verify */

SELECT COUNT(*) AS total_rows,                                   -- expected 208500
       SUM(CAST(is_qty_fixed AS INT))        AS qty_fixed,
       SUM(CAST(is_net_recalculated AS INT)) AS net_recalculated,
       SUM(CASE WHEN unit_selling_price IS NULL THEN 1 ELSE 0 END) AS null_price,
       SUM(CASE WHEN discount_amount    IS NULL THEN 1 ELSE 0 END) AS null_discount,
       SUM(CASE WHEN line_net_amount    IS NULL THEN 1 ELSE 0 END) AS null_net,
       SUM(CASE WHEN tax_rate_pct       IS NULL THEN 1 ELSE 0 END) AS null_tax
FROM prod.order_line_items;


SELECT TOP 100 * FROM prod.order_line_items ORDER BY line_item_id;