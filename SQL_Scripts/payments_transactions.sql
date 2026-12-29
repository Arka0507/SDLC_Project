SELECT *
INTO stg.payments_transactions_clean
FROM stg.payments_transactions;
GO

WITH Deduplicated AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY LTRIM(RTRIM(payment_id))
               ORDER BY (SELECT NULL)
           ) AS rn
    FROM stg.payments_transactions_clean
)
DELETE FROM Deduplicated
WHERE rn > 1;
GO

UPDATE stg.payments_transactions_clean
SET payment_id = LTRIM(RTRIM(payment_id)),
    order_id   = LTRIM(RTRIM(order_id));
GO

UPDATE stg.payments_transactions_clean
SET payment_date = CONVERT(VARCHAR(10),
    COALESCE(
        TRY_CONVERT(DATE, LTRIM(RTRIM(payment_date)), 23),            -- YYYY-MM-DD
        TRY_CONVERT(DATE, LTRIM(RTRIM(payment_date)), 110),           -- MM-DD-YYYY
        TRY_CONVERT(DATE, LTRIM(RTRIM(payment_date)), 103),           -- DD/MM/YYYY
        TRY_CONVERT(DATE, LTRIM(RTRIM(payment_date)), 106),           -- DD-Mon-YYYY
        TRY_CONVERT(DATE, LEFT(LTRIM(RTRIM(payment_date)), 10), 111)  -- YYYY/MM/DD HH:MM:SS
    ), 23);
GO

select * from stg.payments_transactions_clean
go

UPDATE stg.payments_transactions_clean
SET payment_method = CASE
    WHEN NULLIF(LTRIM(RTRIM(payment_method)), '') IS NULL THEN 'UNKNOWN'
    WHEN UPPER(LTRIM(RTRIM(payment_method))) = 'UPI' THEN 'UPI'
    WHEN UPPER(LTRIM(RTRIM(payment_method))) IN ('CC', 'CREDIT CARD') THEN 'Credit Card'
    WHEN UPPER(LTRIM(RTRIM(payment_method))) = 'DEBIT CARD' THEN 'Debit Card'
    WHEN UPPER(LTRIM(RTRIM(payment_method))) = 'NET BANKING' THEN 'Net Banking'
    WHEN UPPER(LTRIM(RTRIM(payment_method))) = 'CASH ON DELIVERY' THEN 'Cash on Delivery'
    WHEN UPPER(LTRIM(RTRIM(payment_method))) = 'WALLET' THEN 'Wallet'
    ELSE LTRIM(RTRIM(payment_method))
END;
GO

UPDATE stg.payments_transactions_clean
SET payment_status = CASE
    WHEN NULLIF(LTRIM(RTRIM(payment_status)), '') IS NULL THEN 'UNKNOWN'
    WHEN LOWER(LTRIM(RTRIM(payment_status))) = 'success' THEN 'Success'
    WHEN LOWER(LTRIM(RTRIM(payment_status))) = 'captured' THEN 'Captured'
    WHEN LOWER(LTRIM(RTRIM(payment_status))) = 'pending' THEN 'Pending'
    WHEN LOWER(LTRIM(RTRIM(payment_status))) = 'failed' THEN 'Failed'
    WHEN LOWER(LTRIM(RTRIM(payment_status))) = 'declined' THEN 'Declined'
    WHEN LOWER(LTRIM(RTRIM(payment_status))) = 'refunded' THEN 'Refunded'
    ELSE LTRIM(RTRIM(payment_status))
END;
GO

-- 7a. Remove currency symbols, commas, and spaces
UPDATE stg.payments_transactions_clean
SET amount_paid = REPLACE(
                      REPLACE(
                          REPLACE(
                              REPLACE(LTRIM(RTRIM(amount_paid)), 'INR', ''),
                              N'₹', ''
                          ),
                          ',', ''
                      ),
                      ' ', ''
                  );
GO

-- 7b. Convert non-numeric values (TBD, NaN, blanks) and negatives to NULL
UPDATE stg.payments_transactions_clean
SET amount_paid = CASE
    WHEN TRY_CAST(amount_paid AS DECIMAL(18,2)) < 0 THEN NULL
    WHEN TRY_CAST(amount_paid AS DECIMAL(18,2)) IS NULL THEN NULL
    ELSE amount_paid
END;
GO

UPDATE stg.payments_transactions_clean
SET gateway_ref = COALESCE(NULLIF(LTRIM(RTRIM(gateway_ref)), ''), 'UNKNOWN');
GO

DROP TABLE IF EXISTS prod.payments_transactions;
GO

CREATE TABLE prod.payments_transactions (
    payment_id      VARCHAR(50)    PRIMARY KEY,
    order_id        VARCHAR(50),
    payment_date    DATE,
    payment_method  VARCHAR(50),
    payment_status  VARCHAR(30),
    amount_paid     DECIMAL(18,2),
    gateway_ref     VARCHAR(100)
);
GO

INSERT INTO prod.payments_transactions
SELECT
    payment_id,
    order_id,
    TRY_CAST(payment_date AS DATE),
    payment_method,
    payment_status,
    TRY_CAST(amount_paid AS DECIMAL(18,2)),
    gateway_ref
FROM stg.payments_transactions_clean;
GO

DROP TABLE IF EXISTS stg.payments_transactions_clean;
GO

SELECT COUNT(*) AS total_prod_rows FROM prod.payments_transactions; -- Expected: 64,600
SELECT * FROM prod.payments_transactions;
GO

use RetailAnalyticsDB
go