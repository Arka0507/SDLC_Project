CREATE DATABASE SDLC_DB;
GO

use SDLC_DB;
Go

create schema stg;
Go

create schema prod;
Go


/* Creating Staging Table */

create table stg.customers (
    customer_id VARCHAR(50),
    full_name VARCHAR(150),
    gender VARCHAR(50),
    birth_year VARCHAR(20),
    email VARCHAR(150),
    phone_number VARCHAR(50),
    city VARCHAR(100),
    loyalty_tier VARCHAR(50),
    signup_date VARCHAR(50)
);

select * from stg.customers_profiles;

select top 10*
from stg.customers_profiles;

/* Creating Production Table */

create table prod.customers_profiles
(
customer_id VARCHAR(50),
    full_name VARCHAR(150),
    gender VARCHAR(30),
    birth_year SMALLINT,
    email VARCHAR(150),
    phone_number VARCHAR(20),
    city VARCHAR(100),
    loyalty_tier VARCHAR(30),
    signup_date DATE,
    
    constraint pk_customers_profiles
        primary key(customer_id)
);
Go

select count(distinct customer_id) as total_customers from stg.customers_profiles;

/* Storing Duplicate Records */

select customer_id, count(*) as total_records
from stg.customers_profiles
group by customer_id
having count(*) > 1;

create table prod.customers_duplicate_audit
(
    customer_id VARCHAR(50),
    full_name VARCHAR(150),
    gender VARCHAR(50),
    birth_year VARCHAR(20),
    email VARCHAR(150),
    phone_number VARCHAR(50),
    city VARCHAR(100),
    loyalty_tier VARCHAR(50),
    signup_date VARCHAR(50),
    issue_description VARCHAR(200)
);

/* Clear previous full-refresh results */

Truncate table prod.customers_profiles;

Truncate table prod.customers_duplicate_audit;

/* Identification of duplicate customer IDs */

insert into prod.customers_duplicate_audit
(
    customer_id,
    full_name,
    gender,
    birth_year,
    email,
    phone_number,
    city,
    loyalty_tier,
    signup_date,
    issue_description

)
select 
    customer_id,
    full_name,
    gender,
    birth_year,
    email,
    phone_number,
    city,
    loyalty_tier,
    signup_date,
    'Duplicate customer ID'
from stg.customers_profiles
where nullif(trim(customer_id), '') in
(
    select trim(customer_id)
    from stg.customers_profiles
    where nullif(trim(customer_id), '') is not null
    group by trim(customer_id)
    having count(*) > 1
);

select * from prod.customers_duplicate_audit;


/* Transform and insert unique records from staging table into production table */

with cleanedcustomers as 

(
   select 
    trim(customer_id) as customer_id,
    nullif(trim(full_name),'') as full_name,
      CASE
          WHEN UPPER(TRIM(gender)) IN ('M', 'MALE')
            THEN 'Male'

          WHEN UPPER(TRIM(gender)) IN ('F', 'FEMALE')
            THEN 'Female'

          WHEN UPPER(TRIM(gender)) = 'OTHER'
            THEN 'Other'

          WHEN UPPER(TRIM(gender)) IN ('U', 'UNKNOWN')
             OR NULLIF(TRIM(gender), '') IS NULL
            THEN 'Unknown'

          ELSE 'Unknown'
       END AS gender,
       
       case
           when TRY_CONVERT(int, trim(birth_year))
              between 1900 and year(getdate())
              then try_convert(smallint, trim(birth_year))
              else null
        end as birth_year,

        nullif(lower(trim(email)),'') as email,

        nullif(trim(phone_number),'') as phone_number,
        
        nullif(trim(city),'') as city,

        case
            when upper(trim(loyalty_tier)) = 'GOLD'
               then 'Gold'
            when upper(trim(loyalty_tier)) = 'SILVER'
                then 'Silver'
            when upper(trim(loyalty_tier)) = 'PLATINUM'
                then 'Platinum'
            else 'Unkown'
        end as loyalty_tier,

        COALESCE
        (
        try_convert(date, trim(signup_date),101),
        try_convert(date, trim(signup_date),103),
        try_convert(date, trim(signup_date),106),
        try_convert(date, trim(signup_date),23),
        try_convert(date, trim(signup_date),120)
        ) as signup_date  

from stg.customers_profiles

where nullif(trim(customer_id),' ') is not null

and trim(customer_id) not in 
    (
    select trim(customer_id)
    from stg.customers_profiles
    where nullif(trim(customer_id), '') is not null
    group by trim(customer_id)
    having count(*) > 1
    )
)

insert into prod.customers_profiles
(
   customer_id,
    full_name,
    gender,
    birth_year,
    email,
    phone_number,
    city,
    loyalty_tier,
    signup_date
)

select 
    customer_id,
    full_name,
    gender,
    birth_year,
    email,
    phone_number,
    city,
    loyalty_tier,
    signup_date

from cleanedcustomers;

/* Cleaning city column inconsistency in the production table */

UPDATE prod.customers_profiles
SET city = 
    case
        when city is null
         or trim(city) = ''
          then 'Unknown'
        when upper(trim(city)) = 'CHENNAI'
          then 'Chennai'
        when upper(trim(city)) = 'BHOPAL'
          then 'Bhopal'
        when upper(trim(city)) = 'KOCHI'
          then 'Kochi'
        when upper(trim(city)) = 'DELHI'
          then 'Delhi'
        when upper(trim(city)) = 'BANGLORE'
          then 'Bengaluru'
        when upper(trim(city)) = 'LUCKNOW'
          then 'Lucknow'
        when upper(trim(city)) = 'KOLKATA'
          then 'Kolkata'
        when upper(trim(city)) = 'SURAT'
          then 'Surat'
        when upper(trim(city)) = 'JAIPUR'
          then 'Jaipur'
        when upper(trim(city)) = 'HYDRABAD'
          then 'Hyderabad'
        when upper(trim(city)) = 'INDORE'
          then 'Indore'
        when upper(trim(city)) = 'CHANDIGORH'
          then 'Chandigarh'
        when upper(trim(city)) = 'MUMBAI'
          then 'Mumbai'
        when upper(trim(city)) = 'PUNE'
          then 'Pune'
        when upper(trim(city)) = 'AHMEDABAD'
          then 'Ahmedabad'
        else trim(city)
    end;

/* Analysis of email quality checking in the production table */

alter table prod.customers_profiles
add email_quality_status varchar(20);

update prod.customers_profiles
set email_quality_status = 
      
      case
           when email is null then 'Missing'
           WHEN email like '%_@_%._%'
            AND email not like '% %'
            AND email not like'%@%@%'
            AND email not like '%..%'
                then 'Valid'
            else 'Invalid'
        end,

    email =
    case
        when nullif(trim(email), '') is null
          or lower(trim(email)) in
             ('no_email', 'n/a', 'na', 'null', 'unknown')
            then null

        when lower(trim(email)) like '%_@_%._%'
         and lower(trim(email)) not like '% %'
         and lower(trim(email)) not like '%@%@%'
         and lower(trim(email)) not like '%..%'
            then lower(trim(email))

        else null
    end;

select 
    email_quality_status,
    count(*) as total_customers
from prod.customers_profiles
group by email_quality_status;


/* Analysis of phone_number checking in the production table */

alter table prod.customers_profiles
add phone_number_status varchar (20);

with cleanedphone as
(
    select customer_id,
           phone_number,

           replace(
            replace(
                replace(
                    replace(
                        replace(trim(phone_number),' ',''),
                    '-',''),
                '(',''),
             ')',''),
           '.','') as standard_phone
 from prod.customers_profiles
 )
 update p
 set 
    phone_number = 
        case
            when c.standard_phone is null
                or lower(c.standard_phone) in
                    ('n/a','na','null','unknown','no_phone')
                 then null
            when c.standard_phone like '-%'
                 then null
            when c.standard_phone like '+%'
                and len(c.standard_phone) between 8 and 16
                and SUBSTRING(c.standard_phone,2,30)
                    not like '%[^0-9]%'
                then c.standard_phone
            when c.standard_phone not like '%[^0-9]%'
             and len(c.standard_phone) between 7 and 15
                THEN c.standard_phone
            else null
        end,

     phone_number_status =
        case
            when c.standard_phone is null
              or lower(c.standard_phone) in
                 ('n/a', 'na', 'null', 'unknown', 'no_phone')
                then 'Missing'

            when c.standard_phone like '-%'
                then 'Invalid'

            when c.standard_phone like '+%'
             and len(c.standard_phone) between 8 AND 16
             and SUBSTRING(c.standard_phone, 2, 30)
                    not like '%[^0-9]%'
                then 'Valid'

            when c.standard_phone NOT LIKE '%[^0-9]%'
             AND LEN(c.standard_phone) BETWEEN 7 AND 15
                then 'Valid'

            else 'Invalid'
        end

from prod.customers_profiles p
inner join cleanedphone c
    on p.customer_id = c.customer_id;
                

/* Checking cleaned customer_profile data from the destinated production table */

select top 100* from prod.customers_profiles;





/* Investigation of handling null values, spaces and additional cleaning procedures */

/* Identification of duplicate IDs in staging */

select 
    TRIM(customer_id) as customer_id,
    count(*) as duplicate_count
from stg.customers_profiles
group by trim(customer_id)
having count(*) > 1;

/* Inspection of duplicate records in staging table */

select *
from stg.customers_profiles
where trim(customer_id) in
(
    select trim(customer_id)
    from stg.customers_profiles
    group by trim(customer_id)
    having count(*) > 1
)
order by customer_id;

SELECT
    gender,
    COUNT(*) AS Total_Customers
FROM stg.customers_profiles
GROUP BY gender
ORDER BY Total_Customers DESC;

select customer_id, birth_year,
    case
        when birth_year < 1920 or birth_year > year(getdate()) then 'Investigate'
        else 'Valid'
    end as birth_year
from stg.customers_profiles;

select 
    count(*) as total_records, 
    sum(case
            when email is null or trim(email) = ''
            then 1 else 0
        end
    ) as Missing_emails

from stg.customers_profiles;


select lower(trim(email)) as email,
count(*) as duplicate_count 
from stg.customers_profiles
where nullif(trim(email), '') is not null
group by lower(trim(email))
having count(*) > 1
order by duplicate_count desc;


WITH RankedCustomers AS (
    SELECT 
        TRIM(customer_id) AS customer_id,
        full_name,
        gender,
        birth_year,
        email,
        phone_number,
        city,
        loyalty_tier,
        signup_date,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(customer_id)
            ORDER BY signup_date DESC 
        ) AS row_number
    FROM stg.customers_profiles
    WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
)

select * 
from RankedCustomers
where row_number = 1;


SELECT COUNT(*) AS valid_emails
FROM stg.customers_profiles
WHERE NULLIF(TRIM(email), '') IS not NULL;


/* Finding which signup_date failed all valid date counts */

select 
     signup_date,
     count(*) as record_count
from stg.customers_profiles
where nullif(trim(signup_date),'') is not null
    and coalesce 
    (
        try_convert(date, trim(signup_date), 101),
        try_convert(date, trim(signup_date), 103),
        try_convert(date, trim(signup_date), 106),
        try_convert(date, trim(signup_date), 23),
        try_convert(date, trim(signup_date), 120)
    ) is null
group by signup_date
order by record_count desc;

/* Data inspection of signup_date */
SELECT 
    CASE 
        WHEN NULLIF(TRIM(signup_date), '') IS NULL THEN 'Blank / NULL'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 23) IS NOT NULL THEN 'ISO (yyyy-mm-dd)'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 120) IS NOT NULL THEN 'Timestamp (yyyy-mm-dd hh:mi:ss)'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 106) IS NOT NULL THEN 'Month Name (dd mon yyyy)'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 103) IS NOT NULL 
         AND TRY_CONVERT(DATE, TRIM(signup_date), 101) IS NULL THEN 'Unambiguous dd/mm/yyyy'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 101) IS NOT NULL 
         AND TRY_CONVERT(DATE, TRIM(signup_date), 103) IS NULL THEN 'Unambiguous mm/dd/yyyy'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 101) IS NOT NULL 
         AND TRY_CONVERT(DATE, TRIM(signup_date), 103) IS NOT NULL THEN 'Ambiguous Slash (both 101 & 103 valid)'
        ELSE 'Failed All Formats'
    END AS date_pattern,
    COUNT(*) AS total_rows
FROM stg.customers_profiles
GROUP BY 
    CASE 
        WHEN NULLIF(TRIM(signup_date), '') IS NULL THEN 'Blank / NULL'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 23) IS NOT NULL THEN 'ISO (yyyy-mm-dd)'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 120) IS NOT NULL THEN 'Timestamp (yyyy-mm-dd hh:mi:ss)'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 106) IS NOT NULL THEN 'Month Name (dd mon yyyy)'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 103) IS NOT NULL 
         AND TRY_CONVERT(DATE, TRIM(signup_date), 101) IS NULL THEN 'Unambiguous dd/mm/yyyy'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 101) IS NOT NULL 
         AND TRY_CONVERT(DATE, TRIM(signup_date), 103) IS NULL THEN 'Unambiguous mm/dd/yyyy'
        WHEN TRY_CONVERT(DATE, TRIM(signup_date), 101) IS NOT NULL 
         AND TRY_CONVERT(DATE, TRIM(signup_date), 103) IS NOT NULL THEN 'Ambiguous Slash (both 101 & 103 valid)'
        ELSE 'Failed All Formats'
    END
ORDER BY total_rows DESC;

select email,
    case
        when nullif(lower(trim(email)), '') is null then Null
        when lower(trim(email)) like '%@%' 
        and lower(trim(email)) like '%.%' and 
        lower(trim(email)) not like '%@%@%'then 'Valid'
        else 'Investigate'
    end as email
from stg.customers_profiles;

