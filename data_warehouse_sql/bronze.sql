
/* Bronze layer: raw Dubai Land Department transactions.
   WARNING: this script drops the table (and its data) if it already exists.
   IDs and measures are typed; transaction_id stays text (may contain dashes).
   instance_date stays text and is converted in the Silver layer.
   Column order must match the CSV header exactly. 
NOTE: I have changed the DDL later */

IF OBJECT_ID('bronze.dld_transactions', 'U') IS NOT NULL
    DROP TABLE bronze.dld_transactions;
GO

CREATE TABLE bronze.dld_transactions (
    transaction_id          NVARCHAR(100),
    procedure_id            INT,
    trans_group_id          INT,
    trans_group_ar          NVARCHAR(100),
    trans_group_en          NVARCHAR(100),
    procedure_name_ar       NVARCHAR(100),
    procedure_name_en       NVARCHAR(100),
    instance_date           date,
    property_type_id        INT,
    property_type_ar        NVARCHAR(255),
    property_type_en        NVARCHAR(255),
    property_sub_type_id    INT,
    property_sub_type_ar    NVARCHAR(255),
    property_sub_type_en    NVARCHAR(255),
    property_usage_ar       NVARCHAR(255),
    property_usage_en       NVARCHAR(255),
    reg_type_id             INT,
    reg_type_ar             NVARCHAR(255),
    reg_type_en             NVARCHAR(255),
    area_id                 INT,
    area_name_ar            NVARCHAR(255),
    area_name_en            NVARCHAR(255),
    building_name_ar        NVARCHAR(500),
    building_name_en        NVARCHAR(500),
    project_number          INT,
    project_name_ar         NVARCHAR(500),
    project_name_en         NVARCHAR(500),
    master_project_en       NVARCHAR(500),
    master_project_ar       NVARCHAR(500),
    nearest_landmark_ar     NVARCHAR(255),
    nearest_landmark_en     NVARCHAR(255),
    nearest_metro_ar        NVARCHAR(255),
    nearest_metro_en        NVARCHAR(255),
    nearest_mall_ar         NVARCHAR(255),
    nearest_mall_en         NVARCHAR(255),
    rooms_ar                NVARCHAR(100),
    rooms_en                NVARCHAR(100),
    has_parking             INT,
    procedure_area          DECIMAL(18,2),
    actual_worth            DECIMAL(18,2),
    meter_sale_price        DECIMAL(18,2),
    rent_value              DECIMAL(18,2),
    meter_rent_price        DECIMAL(18,2),
    no_of_parties_role_1    INT,
    no_of_parties_role_2    INT,
    no_of_parties_role_3    INT
);
GO
/* CHANGE TABLE DATA TYPE AND INSERT Data to bronze.dld_transactions  */ 
-- 1
DECLARE @sql NVARCHAR(MAX) = N'';

SELECT @sql += N'ALTER TABLE bronze.dld_transactions ALTER COLUMN ' 
             + QUOTENAME(COLUMN_NAME) + N' NVARCHAR(500);' + CHAR(13)
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'bronze' 
  AND TABLE_NAME = 'dld_transactions';

EXEC sp_executesql @sql;

--
TRUNCATE TABLE bronze.dld_transactions;

BULK INSERT bronze.dld_transactions
FROM 'C:\Users\tc\Downloads\Dubai_DWH\Transactions.csv'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);
go
ALTER TABLE bronze.dld_transactions
ADD BronzeRowID BIGINT IDENTITY(1,1) NOT NULL;
go
