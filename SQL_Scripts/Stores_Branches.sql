USE RetailAnalyticsDB;
GO

/*
CREATE TABLE prod.stores
(
    store_id VARCHAR(20) PRIMARY KEY,
    store_name VARCHAR(150),
    city VARCHAR(100),
    zone_code VARCHAR(20),
    store_format VARCHAR(50),
    opening_date DATE,
    floor_area DECIMAL(12,2),
    Active_status VARCHAR(10)
);
GO

select * from stg.stores_branches;


SELECT COUNT(*) AS Total_Rows
FROM stg.stores_branches;



SELECT store_id,COUNT(*) AS duplicate_count
FROM stg.stores_branches
GROUP BY store_id
HAVING COUNT(*) > 1;

SELECT * FROM stg.stores_branches
WHERE store_id IN
(SELECT store_id
FROM stg.stores_branches
GROUP BY store_id
HAVING COUNT(*) > 1
)
ORDER BY store_id;

SELECT DISTINCT city
FROM stg.stores_branches
ORDER BY city;
*/

with cleaned_stores as
(
select store_id,Upper(Trim(store_name)) As store_Name, city as original_city,
case when nullif(UPPER(TRIM(city)), '') IS Null
then Null
when UPPER(TRIM(city)) = 'Null'
then Null
WHEN UPPER(TRIM(city)) = 'KOLKATA'
THEN 'Kolkata'
WHEN UPPER(TRIM(city)) = 'DELHI'
THEN 'Delhi'
WHEN UPPER(TRIM(city)) = 'MUMBAI'
THEN 'Mumbai'
WHEN UPPER(TRIM(city)) = 'BENGALURU'
THEN 'Bengaluru'
WHEN UPPER(TRIM(city)) = 'HYDERABAD'
THEN 'Hyderabad'
WHEN UPPER(TRIM(city)) = 'CHENNAI'
THEN 'Chennai'
WHEN UPPER(TRIM(city)) = 'CHANDIGARH'
THEN 'Chandigarh'
WHEN UPPER(TRIM(city)) = 'AHMEDABAD'
THEN 'Ahmedabad'
WHEN UPPER(TRIM(city)) = 'JAIPUR'
THEN 'Jaipur'
WHEN UPPER(TRIM(city)) = 'LUCKNOW'
THEN 'Lucknow'
WHEN UPPER(TRIM(city)) = 'BHOPAL'
THEN 'Bhopal'
WHEN UPPER(TRIM(city)) = 'PUNE'
THEN 'Pune'
WHEN UPPER(TRIM(city)) = 'KOCHI'
THEN 'Kochi'
WHEN UPPER(TRIM(city)) = 'INDORE'
THEN 'Indore'
WHEN UPPER(TRIM(city)) = 'SURAT'
THEN 'Surat'
ELSE TRIM(city)
end as city,

case when nullif(TRIM(zone_code),'') is Null
then 'ZN-99'
when TRIM(zone_code) = 'ZN-888'
then 'ZN-99'
else TRIM(zone_code) end as zone_code,

store_format as original_format,
case when UPPER(trim(store_format))='FLAGSHIP'
then 'Flagship'
when UPPER(trim(store_format))='HIGH STREET'
then 'High Street'
when UPPER(trim(store_format))='MALL KIOSK'
then 'Mall Kiosk'
when UPPER(trim(store_format))='WAREHOUSE OUTLET'
then 'Warehouse Outlet'
when UPPER(trim(store_format))='EXPRESS'
then 'Express'
else 'Unknown'
end as store_format,

case when TRIM(opening_date) = '0000-00-00'
then Null 
when Try_convert(Date,trim(opening_date),106) Is Not Null
then Try_convert(Date,trim(opening_date),106)
when Try_convert(Date,opening_date,103) IS Not Null
then Try_convert(Date,opening_date,103)
else Null
end as opening_date,

floor_area_sqft as original,
case when TRY_CONVERT(DECIMAL(10,2),NULLIF(TRIM(floor_area_sqft), ''))>= 0
then TRY_CONVERT(DECIMAL(10,2),NULLIF(TRIM(floor_area_sqft), ''))
else Null
end as floor_area,

is_active as original_status,
case when UPPER(trim(is_active)) 
IN ('Yes','Y','1','ACTIVE')
then 'Active'
when UPPER(trim(is_active)) 
IN ('No','N','0','Closed')
then 'Inactive'
when Nullif(TRIM(is_active),' ') IS NULL
then 'Unknown'
else 'Unknown'
end as Active_status
from stg.stores_branches),

Rankedstores as (
select *, ROW_NUMBER() over(
PARTITION By store_id order by 
case when city Is Not Null then 1 else 0 end desc,
case when zone_code <> 'ZN-99' then 1 else 0 end desc) 
as rn from cleaned_stores)

Insert into prod.stores
(
store_id,
store_name,
city,
zone_code,
store_format,
opening_date,
floor_area,
Active_status
)
select 
store_id,
store_name,
city,
zone_code,
store_format,
opening_date,
floor_area,
Active_status from Rankedstores 
where rn =1 AND NOT EXISTS
(
    SELECT 1
    FROM prod.stores AS P
    WHERE P.store_id = Rankedstores.store_id
);

select * from prod.stores;























