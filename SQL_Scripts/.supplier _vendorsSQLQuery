USE RetailAnalyticsDB;
GO
CREATE SCHEMA stg;
GO

CREATE SCHEMA prod;
GO
select * from stg.suppliers_vendors;
go

SELECT COUNT(*) AS total_source_rows
FROM stg.suppliers_vendors;
SELECT TOP (20) *
FROM stg.suppliers_vendors
ORDER BY supplier_id;

SELECT supplier_id, COUNT(*) AS occurrence_count
FROM stg.suppliers_vendors
GROUP BY supplier_id
HAVING COUNT(*) > 1
ORDER BY occurrence_count DESC, supplier_id;

SELECT
    supplier_id, vendor_name, contact_email, country,
    avg_lead_time_days, reliability_score, payment_terms,
    COUNT(*) AS identical_row_count
FROM stg.suppliers_vendors
GROUP BY
    supplier_id, vendor_name, contact_email, country,
    avg_lead_time_days, reliability_score, payment_terms
HAVING COUNT(*) > 1
ORDER BY identical_row_count DESC, supplier_id;


SELECT
    COUNT(*) AS total_records,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(vendor_name)), '') IS NULL THEN 1 ELSE 0 END) AS missing_vendor_name,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(contact_email)), '') IS NULL THEN 1 ELSE 0 END) AS missing_email,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(country)), '') IS NULL THEN 1 ELSE 0 END) AS missing_country,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(avg_lead_time_days)), '') IS NULL THEN 1 ELSE 0 END) AS missing_lead_time,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(reliability_score)), '') IS NULL THEN 1 ELSE 0 END) AS missing_reliability,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(payment_terms)), '') IS NULL THEN 1 ELSE 0 END) AS missing_payment_terms
FROM stg.suppliers_vendors;

SELECT DISTINCT country
FROM stg.suppliers_vendors
ORDER BY country;

SELECT DISTINCT payment_terms
FROM stg.suppliers_vendors
ORDER BY payment_terms;

SELECT DISTINCT avg_lead_time_days
FROM stg.suppliers_vendors
ORDER BY avg_lead_time_days;

SELECT DISTINCT reliability_score
FROM stg.suppliers_vendors
ORDER BY reliability_score;

SELECT *
FROM stg.suppliers_vendors
WHERE TRY_CONVERT(DECIMAL(10,2), LTRIM(RTRIM(avg_lead_time_days))) < 0
   OR TRY_CONVERT(DECIMAL(10,2), LTRIM(RTRIM(avg_lead_time_days))) = 999
   OR TRY_CONVERT(DECIMAL(10,2),
        REPLACE(LOWER(LTRIM(RTRIM(reliability_score))), 'stars', '')
      ) < 0
   OR TRY_CONVERT(DECIMAL(10,2),
        REPLACE(LOWER(LTRIM(RTRIM(reliability_score))), 'stars', '')
      ) > 5
   OR LOWER(reliability_score) LIKE '%star%';

   USE RetailAnalyticsDB;
GO
DROP TABLE IF EXISTS prod.suppliers_clean;
GO

WITH ExactDistinct AS
(
    SELECT DISTINCT
        NULLIF(LTRIM(RTRIM(supplier_id)), '') AS supplier_id,
        NULLIF(LTRIM(RTRIM(vendor_name)), '') AS vendor_name,
        NULLIF(LOWER(LTRIM(RTRIM(contact_email))), '') AS contact_email,
        NULLIF(LTRIM(RTRIM(country)), '') AS country_raw,
        NULLIF(LTRIM(RTRIM(avg_lead_time_days)), '') AS lead_time_raw,
        NULLIF(LTRIM(RTRIM(reliability_score)), '') AS reliability_raw,
        NULLIF(LTRIM(RTRIM(payment_terms)), '') AS payment_terms_raw
    FROM stg.suppliers_vendors
),
Parsed AS
(
    SELECT
        supplier_id,
        vendor_name,
        contact_email,
        CASE
            WHEN UPPER(country_raw) IN ('IND', 'INDIA') THEN 'India'
            ELSE country_raw
        END AS country,
        TRY_CONVERT(DECIMAL(10,2), lead_time_raw) AS lead_time_value,
        TRY_CONVERT(
            DECIMAL(10,2),
            NULLIF(REPLACE(LOWER(reliability_raw), 'stars', ''), '')
        ) AS reliability_value,
        CASE
            WHEN UPPER(REPLACE(payment_terms_raw, '-', ' ')) = 'NET 30'
                THEN 'Net 30'
            ELSE payment_terms_raw
        END AS payment_terms
    FROM ExactDistinct
)
SELECT
    supplier_id,
    vendor_name,
    contact_email,
    country,
    CASE WHEN lead_time_value < 0 THEN NULL
         ELSE lead_time_value END AS avg_lead_time_days,
    CASE WHEN reliability_value = -1 THEN NULL
         ELSE reliability_value END AS reliability_score,
    payment_terms,
    CASE
        WHEN lead_time_value IS NULL THEN 'Missing or non-numeric'
        WHEN lead_time_value < 0 THEN 'Invalid negative value'
        WHEN lead_time_value = 999 THEN 'Review: value is 999'
        ELSE 'OK'
    END AS lead_time_status,
    CASE
        WHEN reliability_value IS NULL THEN 'Missing or non-numeric'
        WHEN reliability_value = -1 THEN 'Invalid value: -1'
        WHEN reliability_value > 5 THEN 'Review: above 5'
        ELSE 'OK'
    END AS reliability_status
INTO prod.suppliers_clean
FROM Parsed
WHERE supplier_id IS NOT NULL;
GO


SELECT
    (SELECT COUNT(*) FROM stg.suppliers_vendors) AS staging_rows,
    (SELECT COUNT(*) FROM prod.suppliers_clean) AS cleaned_rows;


    SELECT supplier_id, COUNT(*) AS rows_per_supplier
FROM prod.suppliers_clean
GROUP BY supplier_id
HAVING COUNT(*) > 1
ORDER BY rows_per_supplier DESC, supplier_id;

SELECT *
FROM prod.suppliers_clean
WHERE lead_time_status <> 'OK'
   OR reliability_status <> 'OK'
ORDER BY supplier_id;



SELECT
    SUM(CASE WHEN vendor_name IS NULL THEN 1 ELSE 0 END) AS missing_name,
    SUM(CASE WHEN contact_email IS NULL THEN 1 ELSE 0 END) AS missing_email,
    SUM(CASE WHEN country IS NULL THEN 1 ELSE 0 END) AS missing_country,
    SUM(CASE WHEN avg_lead_time_days IS NULL THEN 1 ELSE 0 END) AS missing_lead_time,
    SUM(CASE WHEN reliability_score IS NULL THEN 1 ELSE 0 END) AS missing_reliability,
    SUM(CASE WHEN payment_terms IS NULL THEN 1 ELSE 0 END) AS missing_payment_terms
FROM prod.suppliers_clean;

SELECT *
FROM prod.suppliers_clean
ORDER BY supplier_id;

ALTER TABLE prod.suppliers_clean
ADD CONSTRAINT PK_suppliers_clean
PRIMARY KEY (supplier_id);
GO

ALTER TABLE prod.suppliers_clean
ADD CONSTRAINT PK_suppliers_clean
PRIMARY KEY (supplier_id);
GO
ALTER TABLE prod.suppliers_clean
ALTER COLUMN supplier_id VARCHAR(50) NOT NULL;
GO


SELECT COUNT(*) AS total_rows FROM prod.suppliers_clean;

SELECT country, COUNT(*) AS rows_count
FROM prod.suppliers_clean
GROUP BY country;
UPDATE prod.suppliers_clean
SET country = CASE UPPER(country)
        WHEN 'INDIA' THEN 'India'
        WHEN 'CHINA' THEN 'China'
        WHEN 'USA' THEN 'USA'
        WHEN 'BANGLADESH' THEN 'Bangladesh'
        WHEN 'GERMANY' THEN 'Germany'
        WHEN 'VIETNAM' THEN 'Vietnam'
        WHEN 'NAN' THEN NULL
        ELSE country
    END,
    vendor_name = CASE WHEN vendor_name IN ('NULL', 'N/A') THEN NULL
        ELSE REPLACE(REPLACE(REPLACE(REPLACE(
             REPLACE(REPLACE(REPLACE(REPLACE(vendor_name,
             'global','Global'), 'supplies','Supplies'),
             'home','Home'), 'prime','Prime'),
             'apparel','Apparel'), 'tech','Tech'),
             'apex','Apex'), 'lifestyle','Lifestyle')
    END,
    contact_email = CASE WHEN contact_email LIKE '%_@_%._%'
        THEN contact_email ELSE NULL END;
GO


USE RetailAnalyticsDB;
GO

UPDATE prod.suppliers_clean
SET vendor_name   = LTRIM(RTRIM(vendor_name)),
    contact_email = LOWER(LTRIM(RTRIM(contact_email))),
    country       = LTRIM(RTRIM(country)),
    payment_terms = LTRIM(RTRIM(payment_terms));

    UPDATE prod.suppliers_clean
SET vendor_name = CASE
        WHEN vendor_name IS NULL OR vendor_name IN ('', 'NULL', 'N/A')
        THEN 'Unknown' ELSE vendor_name END,
    country = CASE
        WHEN country IS NULL OR country IN ('', 'nan')
        THEN 'Unknown' ELSE country END,
    payment_terms = CASE
        WHEN payment_terms IS NULL OR payment_terms = ''
        THEN 'Unknown' ELSE payment_terms END,
    contact_email = CASE
        WHEN contact_email LIKE '%_@_%._%'
        THEN contact_email ELSE NULL END;

        UPDATE prod.suppliers_clean
SET country = CASE country
        WHEN 'India' THEN 'India'
        WHEN 'China' THEN 'China'
        WHEN 'USA' THEN 'USA'
        WHEN 'Bangladesh' THEN 'Bangladesh'
        WHEN 'Germany' THEN 'Germany'
        WHEN 'Vietnam' THEN 'Vietnam'
        ELSE country END,
    vendor_name = REPLACE(REPLACE(REPLACE(REPLACE(
        REPLACE(REPLACE(REPLACE(REPLACE(vendor_name,
        'global','Global'), 'supplies','Supplies'),
        'home','Home'), 'prime','Prime'),
        'apparel','Apparel'), 'tech','Tech'),
        'apex','Apex'), 'lifestyle','Lifestyle');



        SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN vendor_name = 'Unknown' THEN 1 ELSE 0 END) AS unknown_name,
    SUM(CASE WHEN country = 'Unknown' THEN 1 ELSE 0 END) AS unknown_country,
    SUM(CASE WHEN payment_terms = 'Unknown' THEN 1 ELSE 0 END) AS unknown_terms,
    SUM(CASE WHEN contact_email IS NULL THEN 1 ELSE 0 END) AS null_email
FROM prod.suppliers_clean;




USE RetailAnalyticsDB;
GO

DROP TABLE IF EXISTS prod.suppliers_clean;
GO

WITH Trimmed AS (
    -- trim spaces, then remove exact duplicate rows
    SELECT DISTINCT
        LTRIM(RTRIM(supplier_id)) AS supplier_id,
        LTRIM(RTRIM(vendor_name)) AS vendor_name,
        LOWER(LTRIM(RTRIM(contact_email))) AS contact_email,
        LTRIM(RTRIM(country)) AS country,
        LTRIM(RTRIM(avg_lead_time_days)) AS lead_raw,
        LTRIM(RTRIM(reliability_score)) AS score_raw,
        LTRIM(RTRIM(payment_terms)) AS payment_terms
    FROM stg.suppliers_vendors
),
Parsed AS (
    -- convert text to numbers
    SELECT *,
        TRY_CONVERT(DECIMAL(10,2), NULLIF(lead_raw, '')) AS lead_value,
        TRY_CONVERT(DECIMAL(10,2),
            NULLIF(REPLACE(LOWER(score_raw), 'stars', ''), '')) AS score_value
    FROM Trimmed
)
SELECT
    supplier_id,

    CASE WHEN vendor_name IS NULL OR vendor_name IN ('', 'NULL', 'N/A')
         THEN 'Unknown'
         ELSE REPLACE(REPLACE(REPLACE(REPLACE(
              REPLACE(REPLACE(REPLACE(REPLACE(vendor_name,
              'global','Global'), 'supplies','Supplies'),
              'home','Home'), 'prime','Prime'),
              'apparel','Apparel'), 'tech','Tech'),
              'apex','Apex'), 'lifestyle','Lifestyle')
    END AS vendor_name,

    CASE WHEN contact_email LIKE '%_@_%._%' THEN contact_email
         ELSE NULL END AS contact_email,

    CASE UPPER(country)
         WHEN 'IND' THEN 'India'
         WHEN 'INDIA' THEN 'India'
         WHEN 'CHINA' THEN 'China'
         WHEN 'USA' THEN 'USA'
         WHEN 'BANGLADESH' THEN 'Bangladesh'
         WHEN 'GERMANY' THEN 'Germany'
         WHEN 'VIETNAM' THEN 'Vietnam'
         ELSE 'Unknown'
    END AS country,

    CASE WHEN lead_value < 0 THEN NULL
         ELSE lead_value END AS avg_lead_time_days,

    CASE WHEN score_value < 0 THEN NULL
         ELSE score_value END AS reliability_score,

    CASE WHEN payment_terms IS NULL OR payment_terms = '' THEN 'Unknown'
         WHEN UPPER(REPLACE(payment_terms, '-', ' ')) = 'NET 30' THEN 'Net 30'
         ELSE payment_terms
    END AS payment_terms,

    CASE WHEN lead_value IS NULL THEN 'Missing'
         WHEN lead_value < 0 THEN 'Invalid negative'
         WHEN lead_value = 999 THEN 'Review: 999'
         ELSE 'OK' END AS lead_time_status,

    CASE WHEN score_value IS NULL THEN 'Missing'
         WHEN score_value < 0 THEN 'Invalid negative'
         WHEN score_value > 5 THEN 'Review: above 5'
         ELSE 'OK' END AS reliability_status
INTO prod.suppliers_clean
FROM Parsed
WHERE supplier_id <> '';
GO

ALTER TABLE prod.suppliers_clean
ALTER COLUMN supplier_id VARCHAR(50) NOT NULL;
GO

ALTER TABLE prod.suppliers_clean
ADD CONSTRAINT PK_suppliers_clean PRIMARY KEY (supplier_id);
GO

SELECT COUNT(*) AS total_rows FROM prod.suppliers_clean;  
UPDATE prod.suppliers_clean
SET avg_lead_time_days = NULL WHERE avg_lead_time_days = 999;

UPDATE prod.suppliers_clean
SET reliability_score = NULL WHERE reliability_score > 5;
select * from prod.suppliers_clean;



