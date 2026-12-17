
IF OBJECT_ID('silver.dld_transactions', 'U') IS NOT NULL
    DROP TABLE silver.dld_transactions;
GO

CREATE TABLE silver.dld_transactions
(
    SilverID BIGINT IDENTITY(1,1) PRIMARY KEY,
    SourceBronzeRowID BIGINT NOT NULL UNIQUE,

    transaction_id          NVARCHAR(100),
    procedure_id            INT,
    trans_group_id          INT,
    trans_group_ar          NVARCHAR(100),
    trans_group_en          NVARCHAR(100),
    procedure_name_ar       NVARCHAR(100),
    procedure_name_en       NVARCHAR(100),
    instance_date           DATE,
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
    no_of_parties_role_3    INT,

    LoadDate DATETIME2 DEFAULT SYSDATETIME()
);
GO
SELECT COUNT(*) AS TotalRows
FROM bronze.dld_transactions;
go
SELECT TOP 20
    BronzeRowID,
    instance_date,
    TRY_CONVERT(DATE, instance_date, 105) AS ConvertedDate
FROM bronze.dld_transactions
WHERE NULLIF(LTRIM(RTRIM(instance_date)), '') IS NOT NULL;
go
SELECT
    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(procedure_id)), '') IS NOT NULL
         AND TRY_CONVERT(INT, procedure_id) IS NULL
        THEN 1 ELSE 0
    END) AS InvalidProcedureID,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(procedure_area)), '') IS NOT NULL
         AND TRY_CONVERT(DECIMAL(18,2), procedure_area) IS NULL
        THEN 1 ELSE 0
    END) AS InvalidProcedureArea,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(actual_worth)), '') IS NOT NULL
         AND TRY_CONVERT(DECIMAL(18,2), actual_worth) IS NULL
        THEN 1 ELSE 0
    END) AS InvalidActualWorth
FROM bronze.dld_transactions;
go
SELECT
    BronzeRowID,
    actual_worth
FROM bronze.dld_transactions
WHERE NULLIF(LTRIM(RTRIM(actual_worth)), '') IS NOT NULL
  AND TRY_CONVERT(DECIMAL(18,2), actual_worth) IS NULL;
go
SELECT TOP 30
    BronzeRowID,
    CONCAT('[', actual_worth, ']') AS RawActualWorth,
    LEN(actual_worth) AS ValueLength,
    DATALENGTH(actual_worth) AS BytesLength
FROM bronze.dld_transactions
WHERE TRY_CONVERT(DECIMAL(18,2), actual_worth) IS NULL
  AND NULLIF(LTRIM(RTRIM(actual_worth)), '') IS NOT NULL;
go
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @Columns NVARCHAR(MAX);
DECLARE @Expressions NVARCHAR(MAX);
DECLARE @SQL NVARCHAR(MAX);

-- 1. Generate the target column list and conversion expressions
--    from the actual Silver table definition.

;WITH TargetColumns AS
(
    SELECT
        c.column_id,
        c.name AS ColumnName,
        t.name AS TypeName,
        c.max_length,
        c.precision,
        c.scale
    FROM sys.columns c
    INNER JOIN sys.types t
        ON c.user_type_id = t.user_type_id
    WHERE c.object_id = OBJECT_ID(N'silver.dld_transactions')
      AND c.is_identity = 0
      AND c.is_computed = 0
      AND c.name <> N'LoadDate'
),
FormattedColumns AS
(
    SELECT
        column_id,
        ColumnName,
        TypeName,

        CASE
            WHEN TypeName IN (N'decimal', N'numeric')
                THEN TypeName + N'('
                     + CAST(precision AS NVARCHAR(10)) + N','
                     + CAST(scale AS NVARCHAR(10)) + N')'

            WHEN TypeName IN (N'nvarchar', N'nchar')
                THEN TypeName + N'(' +
                     CASE WHEN max_length = -1 THEN N'MAX'
                          ELSE CAST(max_length / 2 AS NVARCHAR(10))
                     END + N')'

            WHEN TypeName IN (N'varchar', N'char', N'varbinary', N'binary')
                THEN TypeName + N'(' +
                     CASE WHEN max_length = -1 THEN N'MAX'
                          ELSE CAST(max_length AS NVARCHAR(10))
                     END + N')'

            WHEN TypeName IN (N'datetime2', N'time', N'datetimeoffset')
                THEN TypeName + N'(' + CAST(scale AS NVARCHAR(10)) + N')'

            ELSE TypeName
        END AS TargetType
    FROM TargetColumns
)
SELECT
    @Columns =
        STRING_AGG(
            CONVERT(NVARCHAR(MAX), QUOTENAME(ColumnName)),
            N','
        ) WITHIN GROUP (ORDER BY column_id),

    @Expressions =
        STRING_AGG(
            CONVERT(NVARCHAR(MAX),
                CASE
                    WHEN ColumnName = N'SourceBronzeRowID'
                        THEN N'b.[BronzeRowID]'

                    WHEN ColumnName = N'instance_date'
                        THEN
                            N'TRY_CONVERT(' + TargetType +
                            N', CASE WHEN LOWER(LTRIM(RTRIM(b.[instance_date]))) ' +
                            N'IN (N'''', N''null'') THEN NULL ' +
                            N'ELSE LTRIM(RTRIM(b.[instance_date])) END, 105)'

                    WHEN TypeName IN
                         (N'nvarchar', N'varchar', N'nchar', N'char')
                        THEN
                            N'CASE WHEN LOWER(LTRIM(RTRIM(b.' +
                            QUOTENAME(ColumnName) +
                            N'))) IN (N'''', N''null'') THEN NULL ' +
                            N'ELSE LTRIM(RTRIM(b.' +
                            QUOTENAME(ColumnName) + N')) END'

                    ELSE
                        N'TRY_CONVERT(' + TargetType +
                        N', CASE WHEN LOWER(LTRIM(RTRIM(b.' +
                        QUOTENAME(ColumnName) +
                        N'))) IN (N'''', N''null'') THEN NULL ' +
                        N'ELSE LTRIM(RTRIM(b.' +
                        QUOTENAME(ColumnName) + N')) END)'
                END
            ),
            N','
        ) WITHIN GROUP (ORDER BY column_id)
FROM FormattedColumns;

-- 2. Validate generated column lists.

IF @Columns IS NULL OR @Expressions IS NULL
    THROW 50001, 'Could not generate the Silver column mapping.', 1;

-- 3. Insert records not previously loaded.

SET @SQL = N'
INSERT INTO silver.dld_transactions
(
    ' + @Columns + N'
)
SELECT
    ' + @Expressions + N'
FROM bronze.dld_transactions AS b
WHERE NOT EXISTS
(
    SELECT 1
    FROM silver.dld_transactions AS s
    WHERE s.SourceBronzeRowID = b.BronzeRowID
);

SELECT @@ROWCOUNT AS InsertedRows;
';

-- 4. Execute safely inside a transaction.

BEGIN TRY
    BEGIN TRANSACTION;

    EXEC sys.sp_executesql @SQL;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
go
SELECT
    (SELECT COUNT(*)
     FROM bronze.dld_transactions) AS BronzeRows,

    (SELECT COUNT(*)
     FROM silver.dld_transactions) AS SilverRows,

    (SELECT COUNT(DISTINCT SourceBronzeRowID)
     FROM silver.dld_transactions) AS UniqueSourceRows;
go
SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE WHEN instance_date IS NULL
             THEN 1 ELSE 0 END) AS NullDates,

    SUM(CASE WHEN actual_worth IS NULL
             THEN 1 ELSE 0 END) AS NullActualWorth,

    SUM(CASE WHEN procedure_area IS NULL
             THEN 1 ELSE 0 END) AS NullProcedureArea,

    SUM(CASE WHEN meter_sale_price IS NULL
             THEN 1 ELSE 0 END) AS NullMeterSalePrice,

    SUM(CASE WHEN rent_value IS NULL
             THEN 1 ELSE 0 END) AS NullRentValue

FROM silver.dld_transactions;
go

SELECT
    s.SourceBronzeRowID,
    b.instance_date AS BronzeDate,
    s.instance_date AS SilverDate,
    b.actual_worth AS BronzeActualWorth,
    s.actual_worth AS SilverActualWorth
FROM silver.dld_transactions AS s
INNER JOIN bronze.dld_transactions AS b
    ON b.BronzeRowID = s.SourceBronzeRowID
WHERE s.instance_date IS NULL
   OR s.actual_worth IS NULL
ORDER BY s.SourceBronzeRowID;
go
SELECT
    trans_group_en,
    COUNT(*) AS TotalRows,

    SUM(CASE
        WHEN rent_value IS NULL THEN 1
        ELSE 0
    END) AS NullRentValue,

    SUM(CASE
        WHEN rent_value IS NOT NULL THEN 1
        ELSE 0
    END) AS AvailableRentValue

FROM silver.dld_transactions
GROUP BY trans_group_en
ORDER BY TotalRows DESC;
go
SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE WHEN procedure_area < 0
             THEN 1 ELSE 0 END) AS NegativeArea,

    SUM(CASE WHEN actual_worth < 0
             THEN 1 ELSE 0 END) AS NegativeActualWorth,

    SUM(CASE WHEN meter_sale_price < 0
             THEN 1 ELSE 0 END) AS NegativeSalePrice,

    SUM(CASE WHEN rent_value < 0
             THEN 1 ELSE 0 END) AS NegativeRentValue,

    SUM(CASE WHEN meter_rent_price < 0
             THEN 1 ELSE 0 END) AS NegativeRentPrice

FROM silver.dld_transactions;
go
SELECT
    s.SourceBronzeRowID,

    b.instance_date AS BronzeDate,
    s.instance_date AS SilverDate,

    b.actual_worth AS BronzeActualWorth,
    s.actual_worth AS SilverActualWorth

FROM silver.dld_transactions AS s
INNER JOIN bronze.dld_transactions AS b
    ON b.BronzeRowID = s.SourceBronzeRowID

WHERE s.instance_date IS NULL
   OR s.actual_worth IS NULL

ORDER BY s.SourceBronzeRowID;
go
DECLARE @SQL NVARCHAR(MAX);

SELECT @SQL =
    STRING_AGG(
        CAST(
            N'
            SELECT
                N''' + REPLACE(c.name, '''', '''''') + N''' AS ColumnName,
                COUNT_BIG(*) AS FailedConversions
            FROM bronze.dld_transactions b
            INNER JOIN silver.dld_transactions s
                ON s.SourceBronzeRowID = b.BronzeRowID
            WHERE
                NULLIF(
                    LOWER(LTRIM(RTRIM(b.' + QUOTENAME(c.name) + N'))),
                    N''''
                ) IS NOT NULL
                AND LOWER(LTRIM(RTRIM(b.' + QUOTENAME(c.name) + N')))
                    <> N''null''
                AND s.' + QUOTENAME(c.name) + N' IS NULL
            HAVING COUNT_BIG(*) > 0
            '
        AS NVARCHAR(MAX)),
        N' UNION ALL '
    )
FROM sys.columns c
INNER JOIN sys.types t
    ON c.user_type_id = t.user_type_id
WHERE c.object_id = OBJECT_ID(N'silver.dld_transactions')
  AND t.name IN (
      N'int', N'bigint', N'smallint', N'tinyint',
      N'decimal', N'numeric', N'float', N'real',
      N'money', N'smallmoney', N'bit'
  )
  AND c.name NOT IN (
      N'SilverID',
      N'SourceBronzeRowID'
  );

IF @SQL IS NOT NULL
BEGIN
    EXEC sys.sp_executesql @SQL;
END
ELSE
BEGIN
    SELECT N'No numeric columns found' AS Result;
END;
go
DECLARE @SQL NVARCHAR(MAX);

SELECT @SQL = STRING_AGG(
    CAST(
        N'SELECT N''' + REPLACE(c.name, '''', '''''') +
        N''' AS ColumnName, COUNT_BIG(*) AS EmptyValues
        FROM silver.dld_transactions
        WHERE ' + QUOTENAME(c.name) +
        N' IS NOT NULL
        AND LTRIM(RTRIM(' + QUOTENAME(c.name) + N')) = N''''
        HAVING COUNT_BIG(*) > 0'
        AS NVARCHAR(MAX)
    ),
    N' UNION ALL '
)
FROM sys.columns c
INNER JOIN sys.types t
    ON c.user_type_id = t.user_type_id
WHERE c.object_id = OBJECT_ID(N'silver.dld_transactions')
  AND t.name IN (N'varchar', N'nvarchar', N'char', N'nchar')
  AND c.name NOT IN (N'SourceBronzeRowID');

IF @SQL IS NOT NULL
    EXEC sys.sp_executesql @SQL;
go
SELECT
    COUNT(*) AS DuplicateGroups,
    SUM(DuplicateCount - 1) AS ExtraDuplicateRows
FROM
(
    SELECT
        transaction_id,
        COUNT(*) AS DuplicateCount
    FROM silver.dld_transactions
    WHERE transaction_id IS NOT NULL
    GROUP BY transaction_id
    HAVING COUNT(*) > 1
) AS D;
go
SELECT
    SUM(CASE WHEN procedure_area = 0 THEN 1 ELSE 0 END) AS ZeroProcedureArea,
    SUM(CASE WHEN actual_worth = 0 THEN 1 ELSE 0 END) AS ZeroActualWorth,
    SUM(CASE WHEN meter_sale_price = 0 THEN 1 ELSE 0 END) AS ZeroMeterSalePrice,
    SUM(CASE WHEN rent_value = 0 THEN 1 ELSE 0 END) AS ZeroRentValue,
    SUM(CASE WHEN meter_rent_price = 0 THEN 1 ELSE 0 END) AS ZeroMeterRentPrice
FROM silver.dld_transactions;
go
SELECT
    SourceBronzeRowID,
    transaction_id,
    trans_group_en,
    procedure_name_en,
    procedure_area,
    actual_worth,
    meter_sale_price,
    rent_value,
    meter_rent_price
FROM silver.dld_transactions
WHERE meter_sale_price = 0
   OR meter_rent_price = 0;
go

SELECT
    COUNT_BIG(*) AS TotalRows,

    COUNT(instance_date) AS ValidDates,

    SUM(CASE
        WHEN instance_date IS NULL
        THEN 1 ELSE 0
    END) AS NullDates,

    MIN(instance_date) AS EarliestDate,

    MAX(instance_date) AS LatestDate,

    SUM(CASE
        WHEN instance_date > CAST(GETDATE() AS DATE)
        THEN 1 ELSE 0
    END) AS FutureDates

FROM silver.dld_transactions;
go
SELECT
    trans_group_en,
    COUNT(*) AS TotalTransactions
FROM silver.dld_transactions
GROUP BY trans_group_en
ORDER BY TotalTransactions DESC;
go
SELECT
    procedure_name_en,
    COUNT(*) AS TotalTransactions
FROM silver.dld_transactions
GROUP BY procedure_name_en
ORDER BY TotalTransactions DESC;
go
SELECT
    COUNT(*) AS TotalRows,

    COUNT(procedure_name_en) AS NonNullValues,

    COUNT(DISTINCT procedure_name_en) AS DistinctProcedures,

    SUM(CASE
        WHEN DATALENGTH(procedure_name_en)
           <> DATALENGTH(LTRIM(RTRIM(procedure_name_en)))
        THEN 1 ELSE 0
    END) AS RowsWithOuterSpaces,

    SUM(CASE
        WHEN procedure_name_en LIKE N'%  %'
        THEN 1 ELSE 0
    END) AS RowsWithRepeatedSpaces

FROM silver.dld_transactions;
go
