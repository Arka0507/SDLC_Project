DROP TABLE IF EXISTS stg.stores_branches_clean;
GO
SELECT * INTO stg.stores_branches_clean FROM stg.stores_branches;
GO

WITH Deduplicated AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY LTRIM(RTRIM(store_id))
               ORDER BY CASE WHEN store_name = LTRIM(RTRIM(store_name)) THEN 0 ELSE 1 END
           ) AS rn
    FROM stg.stores_branches_clean
)
DELETE FROM Deduplicated WHERE rn > 1;
GO

UPDATE stg.stores_branches_clean
SET store_id   = LTRIM(RTRIM(store_id)),
    store_name = LTRIM(RTRIM(store_name));
GO

UPDATE stg.stores_branches_clean
SET city = CASE
    WHEN NULLIF(LTRIM(RTRIM(city)), '') IS NULL
      OR UPPER(LTRIM(RTRIM(city))) IN ('NULL', 'N/A', 'NAN')
    THEN 'UNKNOWN'
    ELSE UPPER(LEFT(LTRIM(RTRIM(city)), 1)) + LOWER(SUBSTRING(LTRIM(RTRIM(city)), 2, LEN(LTRIM(RTRIM(city)))))
END;
GO

UPDATE stg.stores_branches_clean
SET zone_code = CASE
    WHEN NULLIF(LTRIM(RTRIM(zone_code)), '') IS NULL
      OR LTRIM(RTRIM(zone_code)) = 'ZN-888'
    THEN 'UNKNOWN'
    ELSE UPPER(LTRIM(RTRIM(zone_code)))
END;
GO

UPDATE stg.stores_branches_clean
SET store_format = CASE
    WHEN NULLIF(LTRIM(RTRIM(store_format)), '') IS NULL THEN 'UNKNOWN'
    WHEN LOWER(LTRIM(RTRIM(store_format))) = 'warehouse outlet' THEN 'Warehouse Outlet'
    WHEN LOWER(LTRIM(RTRIM(store_format))) = 'high street' THEN 'High Street'
    WHEN LOWER(LTRIM(RTRIM(store_format))) = 'express' THEN 'Express'
    WHEN LOWER(LTRIM(RTRIM(store_format))) = 'flagship' THEN 'Flagship'
    WHEN LOWER(LTRIM(RTRIM(store_format))) = 'mall kiosk' THEN 'Mall Kiosk'
    ELSE LTRIM(RTRIM(store_format))
END;
GO

UPDATE stg.stores_branches_clean
SET opening_date = 
    COALESCE( CONVERT(VARCHAR(10),COALESCE(
        TRY_CONVERT(DATE, LTRIM(RTRIM(opening_date)), 23),
        TRY_CONVERT(DATE, LTRIM(RTRIM(opening_date)), 110),
        TRY_CONVERT(DATE, LTRIM(RTRIM(opening_date)), 103),
        TRY_CONVERT(DATE, LTRIM(RTRIM(opening_date)), 106),
        TRY_CONVERT(DATE, LEFT(LTRIM(RTRIM(opening_date)), 10), 111)
    ), 23),
    opening_date
)
go

select * from  stg.stores_branches_clean
go

UPDATE stg.stores_branches_clean
SET floor_area_sqft = CASE
    WHEN TRY_CAST(LTRIM(RTRIM(floor_area_sqft)) AS DECIMAL(10,2)) > 0
    THEN LTRIM(RTRIM(floor_area_sqft))
    ELSE NULL
END;
GO

UPDATE stg.stores_branches_clean
SET is_active = CASE
    WHEN UPPER(LTRIM(RTRIM(is_active))) IN ('Y', 'YES', '1', 'ACTIVE') THEN 'Active'
    WHEN UPPER(LTRIM(RTRIM(is_active))) IN ('N', 'NO', '0', 'CLOSED') THEN 'Inactive'
    ELSE 'Unknown'
END;
GO

DROP TABLE IF EXISTS prod.stores_branches;
GO
CREATE TABLE prod.stores_branches (
    store_id        VARCHAR(20) PRIMARY KEY,
    store_name      VARCHAR(150),
    city            VARCHAR(50),
    zone_code       VARCHAR(20),
    store_format    VARCHAR(50),
    opening_date    DATE,
    floor_area_sqft DECIMAL(10,2),
    is_active       VARCHAR(20)
);
GO
INSERT INTO prod.stores_branches
SELECT
    store_id, store_name, city, zone_code, store_format,
    TRY_CAST(opening_date AS DATE),
    TRY_CAST(floor_area_sqft AS DECIMAL(10,2)),
    is_active
FROM stg.stores_branches_clean;
GO
DROP TABLE IF EXISTS stg.stores_branches_clean;
GO
SELECT COUNT(*) AS total_rows FROM prod.stores_branches; -- Expected: 145
GO

SELECT * FROM prod.stores_branches
go