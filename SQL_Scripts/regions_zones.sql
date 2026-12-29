SELECT * INTO stg.regions_zones_clean FROM stg.regions_zones;
GO

WITH Deduplicated AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY LTRIM(RTRIM(zone_code))
               ORDER BY LEN(LTRIM(RTRIM(regional_head))) DESC
           ) AS rn
    FROM stg.regions_zones_clean
)
DELETE FROM Deduplicated WHERE rn > 1;
GO

UPDATE stg.regions_zones_clean
SET zone_code      = LTRIM(RTRIM(zone_code)),
    territory_name = LTRIM(RTRIM(territory_name));
GO

UPDATE stg.regions_zones_clean
SET macro_region = CASE
    WHEN LOWER(LTRIM(RTRIM(macro_region))) = 'north zone' THEN 'North Zone'
    WHEN LOWER(LTRIM(RTRIM(macro_region))) = 'south zone' THEN 'South Zone'
    WHEN LOWER(LTRIM(RTRIM(macro_region))) = 'east zone' THEN 'East Zone'
    WHEN LOWER(LTRIM(RTRIM(macro_region))) = 'west zone' THEN 'West Zone'
    WHEN LOWER(LTRIM(RTRIM(macro_region))) = 'central zone' THEN 'Central Zone'
    WHEN LOWER(LTRIM(RTRIM(macro_region))) = 'north-east' THEN 'North-East'
    WHEN LOWER(LTRIM(RTRIM(macro_region))) = 'international' THEN 'International'
    ELSE 'Unassigned'
END;
GO

UPDATE stg.regions_zones_clean
SET regional_head = CASE
    WHEN NULLIF(LTRIM(RTRIM(regional_head)), '') IS NULL
      OR UPPER(LTRIM(RTRIM(regional_head))) = 'N/A'
    THEN 'Unknown'
    ELSE LTRIM(RTRIM(regional_head))
END;
GO



DROP TABLE IF EXISTS prod.regions_zones;
GO
CREATE TABLE prod.regions_zones (
    zone_code      VARCHAR(20) PRIMARY KEY,
    macro_region   VARCHAR(50),
    territory_name VARCHAR(100),
    regional_head  VARCHAR(100)
);
GO
INSERT INTO prod.regions_zones
SELECT zone_code, macro_region, territory_name, regional_head
FROM stg.regions_zones_clean;
GO
DROP TABLE IF EXISTS stg.regions_zones_clean;
GO
SELECT COUNT(*) AS total_rows FROM prod.regions_zones; 
GO

select * from prod.regions_zones
go

DELETE FROM prod.regions_zones
where zone_code='ZN-99'
go