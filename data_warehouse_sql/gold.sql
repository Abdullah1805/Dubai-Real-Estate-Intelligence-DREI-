/* =====================================================
   DREI - GOLD LAYER
   Step 1: Create schema and dimensions
   Source: silver.dld_transactions
   ===================================================== */

IF SCHEMA_ID('gold') IS NULL
    EXEC('CREATE SCHEMA gold');
GO

/* 1. Date Dimension */

CREATE TABLE gold.DimDate
(
    DateKey       INT          NOT NULL,
    FullDate      DATE         NULL,
    [Day]         TINYINT      NULL,
    [Month]       TINYINT      NULL,
    MonthName     NVARCHAR(20) NULL,
    [Quarter]     TINYINT      NULL,
    [Year]        SMALLINT     NULL,
    [Decade]      NVARCHAR(20) NULL,

    CONSTRAINT PK_DimDate
        PRIMARY KEY (DateKey)
);
GO

/* 2. Transaction Group Dimension */

CREATE TABLE gold.DimTransactionGroup
(
    TransactionGroupKey INT IDENTITY(1,1) NOT NULL,
    TransactionGroupID  INT NULL,
    TransactionGroupAR  NVARCHAR(100) NULL,
    TransactionGroupEN  NVARCHAR(100) NULL,

    CONSTRAINT PK_DimTransactionGroup
        PRIMARY KEY (TransactionGroupKey)
);
GO

/* 3. Procedure Dimension */

CREATE TABLE gold.DimProcedure
(
    ProcedureKey    INT IDENTITY(1,1) NOT NULL,
    ProcedureID     INT NULL,
    ProcedureNameAR NVARCHAR(100) NULL,
    ProcedureNameEN NVARCHAR(100) NULL,

    CONSTRAINT PK_DimProcedure
        PRIMARY KEY (ProcedureKey)
);
GO

/* 4. Area Dimension */

CREATE TABLE gold.DimArea
(
    AreaKey      INT IDENTITY(1,1) NOT NULL,
    AreaID       INT NULL,
    AreaNameAR   NVARCHAR(255) NULL,
    AreaNameEN   NVARCHAR(255) NULL,

    CONSTRAINT PK_DimArea
        PRIMARY KEY (AreaKey)
);
GO

/* 5. Property Type Dimension */

CREATE TABLE gold.DimPropertyType
(
    PropertyTypeKey   INT IDENTITY(1,1) NOT NULL,
    PropertyTypeID    INT NULL,
    PropertyTypeAR    NVARCHAR(255) NULL,
    PropertyTypeEN    NVARCHAR(255) NULL,
    PropertySubTypeID INT NULL,
    PropertySubTypeAR NVARCHAR(255) NULL,
    PropertySubTypeEN NVARCHAR(255) NULL,
    PropertyUsageAR   NVARCHAR(255) NULL,
    PropertyUsageEN   NVARCHAR(255) NULL,

    CONSTRAINT PK_DimPropertyType
        PRIMARY KEY (PropertyTypeKey)
);
GO

/* 6. Project Dimension */

CREATE TABLE gold.DimProject
(
    ProjectKey     INT IDENTITY(1,1) NOT NULL,
    ProjectNumber  INT NULL,
    ProjectNameAR  NVARCHAR(500) NULL,
    ProjectNameEN  NVARCHAR(500) NULL,

    CONSTRAINT PK_DimProject
        PRIMARY KEY (ProjectKey)
);
GO

/* 7. Master Project Dimension */

CREATE TABLE gold.DimMasterProject
(
    MasterProjectKey  INT IDENTITY(1,1) NOT NULL,
    MasterProjectAR   NVARCHAR(500) NULL,
    MasterProjectEN   NVARCHAR(500) NULL,

    CONSTRAINT PK_DimMasterProject
        PRIMARY KEY (MasterProjectKey)
);
GO
/*==============================================================
  DREI - GOLD LAYER
  Full Reload
  Source: silver.dld_transactions
  Grain: One row per source record
==============================================================*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    /* 1. Create Fact if it does not exist */

    IF OBJECT_ID('gold.Fact_DLD_Transactions', 'U') IS NULL
    BEGIN
        CREATE TABLE gold.Fact_DLD_Transactions
        (
            TransactionFactKey BIGINT IDENTITY(1,1) NOT NULL,
            SourceBronzeRowID BIGINT NOT NULL,
            TransactionID NVARCHAR(100) NULL,

            DateKey INT NOT NULL,
            TransactionGroupKey INT NOT NULL,
            ProcedureKey INT NOT NULL,
            AreaKey INT NOT NULL,
            PropertyTypeKey INT NOT NULL,
            ProjectKey INT NOT NULL,
            MasterProjectKey INT NOT NULL,

            PropertyUsageAR NVARCHAR(255) NULL,
            PropertyUsageEN NVARCHAR(255) NULL,

            ProcedureArea DECIMAL(18,2) NULL,
            ActualWorth DECIMAL(18,2) NULL,
            MeterSalePrice DECIMAL(18,2) NULL,
            RentValue DECIMAL(18,2) NULL,
            MeterRentPrice DECIMAL(18,2) NULL,

            NoOfPartiesRole1 INT NULL,
            NoOfPartiesRole2 INT NULL,
            NoOfPartiesRole3 INT NULL,

            CONSTRAINT PK_Fact_DLD_Transactions
                PRIMARY KEY (TransactionFactKey),

            CONSTRAINT UQ_Fact_SourceBronzeRowID
                UNIQUE (SourceBronzeRowID),

            CONSTRAINT FK_Fact_Date
                FOREIGN KEY (DateKey)
                REFERENCES gold.DimDate(DateKey),

            CONSTRAINT FK_Fact_TransactionGroup
                FOREIGN KEY (TransactionGroupKey)
                REFERENCES gold.DimTransactionGroup(TransactionGroupKey),

            CONSTRAINT FK_Fact_Procedure
                FOREIGN KEY (ProcedureKey)
                REFERENCES gold.DimProcedure(ProcedureKey),

            CONSTRAINT FK_Fact_Area
                FOREIGN KEY (AreaKey)
                REFERENCES gold.DimArea(AreaKey),

            CONSTRAINT FK_Fact_PropertyType
                FOREIGN KEY (PropertyTypeKey)
                REFERENCES gold.DimPropertyType(PropertyTypeKey),

            CONSTRAINT FK_Fact_Project
                FOREIGN KEY (ProjectKey)
                REFERENCES gold.DimProject(ProjectKey),

            CONSTRAINT FK_Fact_MasterProject
                FOREIGN KEY (MasterProjectKey)
                REFERENCES gold.DimMasterProject(MasterProjectKey)
        );
    END;

    /* Support PropertyUsage columns if Fact already existed */

    IF COL_LENGTH('gold.Fact_DLD_Transactions', 'PropertyUsageAR') IS NULL
        ALTER TABLE gold.Fact_DLD_Transactions
        ADD PropertyUsageAR NVARCHAR(255) NULL;

    IF COL_LENGTH('gold.Fact_DLD_Transactions', 'PropertyUsageEN') IS NULL
        ALTER TABLE gold.Fact_DLD_Transactions
        ADD PropertyUsageEN NVARCHAR(255) NULL;


    /* 2. Clear previous Gold data */

    DELETE FROM gold.Fact_DLD_Transactions;

    DELETE FROM gold.DimTransactionGroup;
    DELETE FROM gold.DimProcedure;
    DELETE FROM gold.DimArea;
    DELETE FROM gold.DimPropertyType;
    DELETE FROM gold.DimProject;
    DELETE FROM gold.DimMasterProject;
    DELETE FROM gold.DimDate;


    /* Reset surrogate keys */

    DBCC CHECKIDENT ('gold.DimTransactionGroup', RESEED, 0)
        WITH NO_INFOMSGS;

    DBCC CHECKIDENT ('gold.DimProcedure', RESEED, 0)
        WITH NO_INFOMSGS;

    DBCC CHECKIDENT ('gold.DimArea', RESEED, 0)
        WITH NO_INFOMSGS;

    DBCC CHECKIDENT ('gold.DimPropertyType', RESEED, 0)
        WITH NO_INFOMSGS;

    DBCC CHECKIDENT ('gold.DimProject', RESEED, 0)
        WITH NO_INFOMSGS;

    DBCC CHECKIDENT ('gold.DimMasterProject', RESEED, 0)
        WITH NO_INFOMSGS;


    /* 3. Ensure natural key indexes */

    IF NOT EXISTS
    (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID('gold.DimTransactionGroup')
          AND name = 'UX_DimTransactionGroup_ID'
    )
    CREATE UNIQUE INDEX UX_DimTransactionGroup_ID
    ON gold.DimTransactionGroup(TransactionGroupID)
    WHERE TransactionGroupID IS NOT NULL;


    IF NOT EXISTS
    (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID('gold.DimProcedure')
          AND name = 'UX_DimProcedure_ID'
    )
    CREATE UNIQUE INDEX UX_DimProcedure_ID
    ON gold.DimProcedure(ProcedureID)
    WHERE ProcedureID IS NOT NULL;


    IF NOT EXISTS
    (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID('gold.DimArea')
          AND name = 'UX_DimArea_ID'
    )
    CREATE UNIQUE INDEX UX_DimArea_ID
    ON gold.DimArea(AreaID)
    WHERE AreaID IS NOT NULL;


    IF NOT EXISTS
    (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID('gold.DimPropertyType')
          AND name = 'UX_DimPropertyType_WithSubType'
    )
    CREATE UNIQUE INDEX UX_DimPropertyType_WithSubType
    ON gold.DimPropertyType(PropertyTypeID, PropertySubTypeID)
    WHERE PropertyTypeID IS NOT NULL
      AND PropertySubTypeID IS NOT NULL;


    IF NOT EXISTS
    (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID('gold.DimPropertyType')
          AND name = 'UX_DimPropertyType_WithoutSubType'
    )
    CREATE UNIQUE INDEX UX_DimPropertyType_WithoutSubType
    ON gold.DimPropertyType(PropertyTypeID)
    WHERE PropertyTypeID IS NOT NULL
      AND PropertySubTypeID IS NULL;


    IF NOT EXISTS
    (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID('gold.DimProject')
          AND name = 'UX_DimProject_Number'
    )
    CREATE UNIQUE INDEX UX_DimProject_Number
    ON gold.DimProject(ProjectNumber)
    WHERE ProjectNumber IS NOT NULL;


    IF NOT EXISTS
    (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID('gold.DimDate')
          AND name = 'UX_DimDate_FullDate'
    )
    CREATE UNIQUE INDEX UX_DimDate_FullDate
    ON gold.DimDate(FullDate)
    WHERE FullDate IS NOT NULL;


    /* 4. DimDate */

    INSERT INTO gold.DimDate
    (
        DateKey, FullDate, [Day], [Month],
        MonthName, [Quarter], [Year], Decade
    )
    VALUES
    (
        -1, NULL, NULL, NULL, NULL, NULL, NULL, NULL
    );

    DECLARE @MinDate DATE;
    DECLARE @MaxDate DATE;

    SELECT
        @MinDate = MIN(instance_date),
        @MaxDate = MAX(instance_date)
    FROM silver.dld_transactions;

    IF @MinDate IS NOT NULL
    BEGIN
        ;WITH DateSeries AS
        (
            SELECT @MinDate AS CalendarDate

            UNION ALL

            SELECT DATEADD(DAY, 1, CalendarDate)
            FROM DateSeries
            WHERE CalendarDate < @MaxDate
        )
        INSERT INTO gold.DimDate
        (
            DateKey, FullDate, [Day], [Month],
            MonthName, [Quarter], [Year], Decade
        )
        SELECT
            CONVERT(INT, CONVERT(CHAR(8), CalendarDate, 112)),
            CalendarDate,
            DAY(CalendarDate),
            MONTH(CalendarDate),
            DATENAME(MONTH, CalendarDate),
            DATEPART(QUARTER, CalendarDate),
            YEAR(CalendarDate),
            CONCAT((YEAR(CalendarDate) / 10) * 10, 's')
        FROM DateSeries
        OPTION (MAXRECURSION 0);
    END;


    /* 5. DimTransactionGroup */

    INSERT INTO gold.DimTransactionGroup
    (
        TransactionGroupID,
        TransactionGroupAR,
        TransactionGroupEN
    )
    VALUES (NULL, N'Unknown', N'Unknown');

    INSERT INTO gold.DimTransactionGroup
    (
        TransactionGroupID,
        TransactionGroupAR,
        TransactionGroupEN
    )
    SELECT
        trans_group_id,
        MAX(trans_group_ar),
        MAX(trans_group_en)
    FROM silver.dld_transactions
    WHERE trans_group_id IS NOT NULL
    GROUP BY trans_group_id;


    /* 6. DimProcedure */

    INSERT INTO gold.DimProcedure
    (
        ProcedureID,
        ProcedureNameAR,
        ProcedureNameEN
    )
    VALUES (NULL, N'Unknown', N'Unknown');

    INSERT INTO gold.DimProcedure
    (
        ProcedureID,
        ProcedureNameAR,
        ProcedureNameEN
    )
    SELECT
        procedure_id,
        MAX(procedure_name_ar),
        MAX(procedure_name_en)
    FROM silver.dld_transactions
    WHERE procedure_id IS NOT NULL
    GROUP BY procedure_id;


    /* 7. DimArea */

    INSERT INTO gold.DimArea
    (
        AreaID,
        AreaNameAR,
        AreaNameEN
    )
    VALUES (NULL, N'Unknown', N'Unknown');

    INSERT INTO gold.DimArea
    (
        AreaID,
        AreaNameAR,
        AreaNameEN
    )
    SELECT
        area_id,
        MAX(area_name_ar),
        MAX(area_name_en)
    FROM silver.dld_transactions
    WHERE area_id IS NOT NULL
    GROUP BY area_id;


    /* 8. DimPropertyType */

    INSERT INTO gold.DimPropertyType
    (
        PropertyTypeID,
        PropertyTypeAR,
        PropertyTypeEN,
        PropertySubTypeID,
        PropertySubTypeAR,
        PropertySubTypeEN,
        PropertyUsageAR,
        PropertyUsageEN
    )
    VALUES
    (
        NULL, N'Unknown', N'Unknown',
        NULL, N'Unknown', N'Unknown',
        NULL, NULL
    );

    INSERT INTO gold.DimPropertyType
    (
        PropertyTypeID,
        PropertyTypeAR,
        PropertyTypeEN,
        PropertySubTypeID,
        PropertySubTypeAR,
        PropertySubTypeEN,
        PropertyUsageAR,
        PropertyUsageEN
    )
    SELECT
        property_type_id,
        MAX(property_type_ar),
        MAX(property_type_en),
        property_sub_type_id,
        MAX(property_sub_type_ar),
        MAX(property_sub_type_en),
        NULL,
        NULL
    FROM silver.dld_transactions
    WHERE property_type_id IS NOT NULL
    GROUP BY
        property_type_id,
        property_sub_type_id;


    /* 9. DimProject */

    INSERT INTO gold.DimProject
    (
        ProjectNumber,
        ProjectNameAR,
        ProjectNameEN
    )
    VALUES (NULL, N'Unknown', N'Unknown');

    INSERT INTO gold.DimProject
    (
        ProjectNumber,
        ProjectNameAR,
        ProjectNameEN
    )
    SELECT
        project_number,
        MAX(project_name_ar),
        MAX(project_name_en)
    FROM silver.dld_transactions
    WHERE project_number IS NOT NULL
    GROUP BY project_number;


    /* 10. DimMasterProject */

    INSERT INTO gold.DimMasterProject
    (
        MasterProjectAR,
        MasterProjectEN
    )
    VALUES (N'Unknown', N'Unknown');

    INSERT INTO gold.DimMasterProject
    (
        MasterProjectAR,
        MasterProjectEN
    )
    SELECT
        master_project_ar,
        master_project_en
    FROM silver.dld_transactions
    WHERE master_project_ar IS NOT NULL
       OR master_project_en IS NOT NULL
    GROUP BY
        master_project_ar,
        master_project_en;


    /* 11. Fact */

    INSERT INTO gold.Fact_DLD_Transactions
    (
        SourceBronzeRowID,
        TransactionID,
        DateKey,
        TransactionGroupKey,
        ProcedureKey,
        AreaKey,
        PropertyTypeKey,
        ProjectKey,
        MasterProjectKey,
        PropertyUsageAR,
        PropertyUsageEN,
        ProcedureArea,
        ActualWorth,
        MeterSalePrice,
        RentValue,
        MeterRentPrice,
        NoOfPartiesRole1,
        NoOfPartiesRole2,
        NoOfPartiesRole3
    )
    SELECT
        s.SourceBronzeRowID,
        s.transaction_id,

        COALESCE(
            CONVERT(INT, CONVERT(CHAR(8), s.instance_date, 112)),
            -1
        ),

        COALESCE(tg.TransactionGroupKey,
            (SELECT TransactionGroupKey
             FROM gold.DimTransactionGroup
             WHERE TransactionGroupID IS NULL)),

        COALESCE(pr.ProcedureKey,
            (SELECT ProcedureKey
             FROM gold.DimProcedure
             WHERE ProcedureID IS NULL)),

        COALESCE(ar.AreaKey,
            (SELECT AreaKey
             FROM gold.DimArea
             WHERE AreaID IS NULL)),

        COALESCE(pt.PropertyTypeKey,
            (SELECT PropertyTypeKey
             FROM gold.DimPropertyType
             WHERE PropertyTypeID IS NULL
               AND PropertySubTypeID IS NULL)),

        COALESCE(pj.ProjectKey,
            (SELECT ProjectKey
             FROM gold.DimProject
             WHERE ProjectNumber IS NULL)),

        COALESCE(mp.MasterProjectKey,
            (SELECT MasterProjectKey
             FROM gold.DimMasterProject
             WHERE MasterProjectAR = N'Unknown'
               AND MasterProjectEN = N'Unknown')),

        s.property_usage_ar,
        s.property_usage_en,

        s.procedure_area,
        s.actual_worth,
        s.meter_sale_price,
        s.rent_value,
        s.meter_rent_price,

        s.no_of_parties_role_1,
        s.no_of_parties_role_2,
        s.no_of_parties_role_3

    FROM silver.dld_transactions AS s

    LEFT JOIN gold.DimTransactionGroup AS tg
        ON tg.TransactionGroupID = s.trans_group_id

    LEFT JOIN gold.DimProcedure AS pr
        ON pr.ProcedureID = s.procedure_id

    LEFT JOIN gold.DimArea AS ar
        ON ar.AreaID = s.area_id

    LEFT JOIN gold.DimPropertyType AS pt
        ON pt.PropertyTypeID = s.property_type_id
       AND
       (
            pt.PropertySubTypeID = s.property_sub_type_id
            OR
            (
                pt.PropertySubTypeID IS NULL
                AND s.property_sub_type_id IS NULL
            )
       )

    LEFT JOIN gold.DimProject AS pj
        ON pj.ProjectNumber = s.project_number

    LEFT JOIN gold.DimMasterProject AS mp
        ON
        (
            mp.MasterProjectAR = s.master_project_ar
            OR
            (
                mp.MasterProjectAR IS NULL
                AND s.master_project_ar IS NULL
            )
        )
        AND
        (
            mp.MasterProjectEN = s.master_project_en
            OR
            (
                mp.MasterProjectEN IS NULL
                AND s.master_project_en IS NULL
            )
        );


    /* 12. Validate row count */

    DECLARE @SilverCount BIGINT;
    DECLARE @FactCount BIGINT;

    SELECT @SilverCount = COUNT_BIG(*)
    FROM silver.dld_transactions;

    SELECT @FactCount = COUNT_BIG(*)
    FROM gold.Fact_DLD_Transactions;

    IF @SilverCount <> @FactCount
        THROW 50001, 'Fact row count does not match Silver.', 1;


    /* Verify every source record is represented once */

    IF EXISTS
    (
        SELECT SourceBronzeRowID
        FROM gold.Fact_DLD_Transactions
        GROUP BY SourceBronzeRowID
        HAVING COUNT_BIG(*) > 1
    )
        THROW 50002, 'Duplicate source records in Fact.', 1;


    COMMIT TRANSACTION;

    PRINT 'Gold Layer loaded successfully.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;


/*==============================================================
  13. LOAD SUMMARY
==============================================================*/

SELECT 'Silver' AS TableName, COUNT_BIG(*) AS RowsCount
FROM silver.dld_transactions

UNION ALL

SELECT 'Fact_DLD_Transactions', COUNT_BIG(*)
FROM gold.Fact_DLD_Transactions

UNION ALL

SELECT 'DimDate', COUNT_BIG(*) FROM gold.DimDate

UNION ALL

SELECT 'DimTransactionGroup', COUNT_BIG(*)
FROM gold.DimTransactionGroup

UNION ALL

SELECT 'DimProcedure', COUNT_BIG(*)
FROM gold.DimProcedure

UNION ALL

SELECT 'DimArea', COUNT_BIG(*)
FROM gold.DimArea

UNION ALL

SELECT 'DimPropertyType', COUNT_BIG(*)
FROM gold.DimPropertyType

UNION ALL

SELECT 'DimProject', COUNT_BIG(*)
FROM gold.DimProject

UNION ALL

SELECT 'DimMasterProject', COUNT_BIG(*)
FROM gold.DimMasterProject;


/* Unknown member usage */

SELECT
    COUNT_BIG(*) AS FactRows,

    SUM(CASE WHEN DateKey = -1
        THEN 1 ELSE 0 END) AS UnknownDates,

    SUM(CASE WHEN ProjectKey =
        (SELECT ProjectKey
         FROM gold.DimProject
         WHERE ProjectNumber IS NULL)
        THEN 1 ELSE 0 END) AS UnknownProjects,

    SUM(CASE WHEN MasterProjectKey =
        (SELECT MasterProjectKey
         FROM gold.DimMasterProject
         WHERE MasterProjectAR = N'Unknown'
           AND MasterProjectEN = N'Unknown')
        THEN 1 ELSE 0 END) AS UnknownMasterProjects

FROM gold.Fact_DLD_Transactions;

go

DECLARE @UnknownProjectKey INT;
DECLARE @UnknownMasterProjectKey INT;

SELECT @UnknownProjectKey = ProjectKey
FROM gold.DimProject
WHERE ProjectNumber IS NULL;

SELECT @UnknownMasterProjectKey = MasterProjectKey
FROM gold.DimMasterProject
WHERE MasterProjectAR = N'Unknown'
  AND MasterProjectEN = N'Unknown';
go
SELECT
    COUNT_BIG(*) AS FactRows,

    COUNT_BIG(CASE
        WHEN DateKey = -1 THEN 1
    END) AS UnknownDates,

    COUNT_BIG(CASE
        WHEN ProjectKey = @UnknownProjectKey THEN 1
    END) AS UnknownProjects,

    COUNT_BIG(CASE
        WHEN MasterProjectKey = @UnknownMasterProjectKey THEN 1
    END) AS UnknownMasterProjects

FROM gold.Fact_DLD_Transactions;
go
/* ============================================================
   DREI - Gold Layer
   Phase 1: Financial & Area Measures Audit
   Purpose: Understand measure quality by transaction group
            and procedure before defining Power BI metrics.

   Read-only audit. No tables are created or modified.
   ============================================================ */

SET NOCOUNT ON;

-- ------------------------------------------------------------
-- 1. Transaction distribution by group and procedure
-- ------------------------------------------------------------

PRINT '1. Transaction Distribution';

SELECT
    tg.TransactionGroupEN,
    p.ProcedureNameEN,
    COUNT_BIG(*) AS TransactionCount,

    SUM(CASE WHEN f.ActualWorth IS NOT NULL
             THEN 1 ELSE 0 END) AS ActualWorthAvailable,

    SUM(CASE WHEN f.ProcedureArea IS NOT NULL
             THEN 1 ELSE 0 END) AS ProcedureAreaAvailable,

    SUM(CASE WHEN f.MeterSalePrice IS NOT NULL
             THEN 1 ELSE 0 END) AS MeterSalePriceAvailable,

    SUM(CASE WHEN f.RentValue IS NOT NULL
             THEN 1 ELSE 0 END) AS RentValueAvailable,

    SUM(CASE WHEN f.MeterRentPrice IS NOT NULL
             THEN 1 ELSE 0 END) AS MeterRentPriceAvailable

FROM gold.Fact_DLD_Transactions f
JOIN gold.DimTransactionGroup tg
    ON f.TransactionGroupKey = tg.TransactionGroupKey
JOIN gold.DimProcedure p
    ON f.ProcedureKey = p.ProcedureKey

GROUP BY
    tg.TransactionGroupEN,
    p.ProcedureNameEN

ORDER BY
    tg.TransactionGroupEN,
    TransactionCount DESC;


-- ------------------------------------------------------------
-- 2. NULL, ZERO and NEGATIVE values by transaction group
-- ------------------------------------------------------------

PRINT '2. Measure Completeness and Value Checks';

SELECT
    tg.TransactionGroupEN,
    COUNT_BIG(*) AS TotalRows,

    SUM(CASE WHEN f.ActualWorth IS NULL
             THEN 1 ELSE 0 END) AS ActualWorth_Null,
    SUM(CASE WHEN f.ActualWorth = 0
             THEN 1 ELSE 0 END) AS ActualWorth_Zero,
    SUM(CASE WHEN f.ActualWorth < 0
             THEN 1 ELSE 0 END) AS ActualWorth_Negative,

    SUM(CASE WHEN f.ProcedureArea IS NULL
             THEN 1 ELSE 0 END) AS ProcedureArea_Null,
    SUM(CASE WHEN f.ProcedureArea = 0
             THEN 1 ELSE 0 END) AS ProcedureArea_Zero,
    SUM(CASE WHEN f.ProcedureArea < 0
             THEN 1 ELSE 0 END) AS ProcedureArea_Negative,

    SUM(CASE WHEN f.MeterSalePrice IS NULL
             THEN 1 ELSE 0 END) AS MeterSalePrice_Null,
    SUM(CASE WHEN f.MeterSalePrice = 0
             THEN 1 ELSE 0 END) AS MeterSalePrice_Zero,
    SUM(CASE WHEN f.MeterSalePrice < 0
             THEN 1 ELSE 0 END) AS MeterSalePrice_Negative,

    SUM(CASE WHEN f.RentValue IS NULL
             THEN 1 ELSE 0 END) AS RentValue_Null,
    SUM(CASE WHEN f.RentValue = 0
             THEN 1 ELSE 0 END) AS RentValue_Zero,
    SUM(CASE WHEN f.RentValue < 0
             THEN 1 ELSE 0 END) AS RentValue_Negative,

    SUM(CASE WHEN f.MeterRentPrice IS NULL
             THEN 1 ELSE 0 END) AS MeterRentPrice_Null,
    SUM(CASE WHEN f.MeterRentPrice = 0
             THEN 1 ELSE 0 END) AS MeterRentPrice_Zero,
    SUM(CASE WHEN f.MeterRentPrice < 0
             THEN 1 ELSE 0 END) AS MeterRentPrice_Negative

FROM gold.Fact_DLD_Transactions f
JOIN gold.DimTransactionGroup tg
    ON f.TransactionGroupKey = tg.TransactionGroupKey

GROUP BY
    tg.TransactionGroupEN

ORDER BY
    tg.TransactionGroupEN;


-- ------------------------------------------------------------
-- 3. Distribution statistics by group and procedure
-- ------------------------------------------------------------

PRINT '3. Measure Distribution Statistics';

SELECT
    tg.TransactionGroupEN,
    p.ProcedureNameEN,
    COUNT_BIG(*) AS TransactionCount,

    MIN(f.ActualWorth) AS ActualWorth_Min,
    MAX(f.ActualWorth) AS ActualWorth_Max,
    AVG(CAST(f.ActualWorth AS DECIMAL(28,4)))
        AS ActualWorth_Avg,

    MIN(f.ProcedureArea) AS ProcedureArea_Min,
    MAX(f.ProcedureArea) AS ProcedureArea_Max,
    AVG(CAST(f.ProcedureArea AS DECIMAL(28,4)))
        AS ProcedureArea_Avg,

    MIN(f.MeterSalePrice) AS MeterSalePrice_Min,
    MAX(f.MeterSalePrice) AS MeterSalePrice_Max,
    AVG(CAST(f.MeterSalePrice AS DECIMAL(28,4)))
        AS MeterSalePrice_Avg,

    MIN(f.RentValue) AS RentValue_Min,
    MAX(f.RentValue) AS RentValue_Max,
    AVG(CAST(f.RentValue AS DECIMAL(28,4)))
        AS RentValue_Avg,

    MIN(f.MeterRentPrice) AS MeterRentPrice_Min,
    MAX(f.MeterRentPrice) AS MeterRentPrice_Max,
    AVG(CAST(f.MeterRentPrice AS DECIMAL(28,4)))
        AS MeterRentPrice_Avg

FROM gold.Fact_DLD_Transactions f
JOIN gold.DimTransactionGroup tg
    ON f.TransactionGroupKey = tg.TransactionGroupKey
JOIN gold.DimProcedure p
    ON f.ProcedureKey = p.ProcedureKey

GROUP BY
    tg.TransactionGroupEN,
    p.ProcedureNameEN

ORDER BY
    tg.TransactionGroupEN,
    TransactionCount DESC;


-- ------------------------------------------------------------
-- 4. Median values by transaction group
-- Median is less sensitive to extreme values than average.
-- ------------------------------------------------------------

PRINT '4. Median Statistics';

SELECT DISTINCT
    tg.TransactionGroupEN,

    PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY f.ActualWorth)
        OVER (PARTITION BY tg.TransactionGroupEN)
        AS ActualWorth_Median,

    PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY f.ProcedureArea)
        OVER (PARTITION BY tg.TransactionGroupEN)
        AS ProcedureArea_Median,

    PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY f.MeterSalePrice)
        OVER (PARTITION BY tg.TransactionGroupEN)
        AS MeterSalePrice_Median,

    PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY f.RentValue)
        OVER (PARTITION BY tg.TransactionGroupEN)
        AS RentValue_Median,

    PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY f.MeterRentPrice)
        OVER (PARTITION BY tg.TransactionGroupEN)
        AS MeterRentPrice_Median

FROM gold.Fact_DLD_Transactions f
JOIN gold.DimTransactionGroup tg
    ON f.TransactionGroupKey = tg.TransactionGroupKey

ORDER BY
    tg.TransactionGroupEN;


-- ------------------------------------------------------------
-- 5. Cross-check sale price per sqm against actual worth/area
-- Diagnostic only. Does not assume these fields are equivalent.
-- ------------------------------------------------------------

PRINT '5. Sale Price Consistency Check';

SELECT
    tg.TransactionGroupEN,
    p.ProcedureNameEN,

    COUNT_BIG(*) AS EligibleRows,

    AVG(CAST(f.MeterSalePrice AS DECIMAL(28,4)))
        AS RecordedMeterSalePrice_Avg,

    AVG(
        CAST(
            f.ActualWorth / NULLIF(f.ProcedureArea, 0)
            AS DECIMAL(28,4)
        )
    ) AS CalculatedWorthPerArea_Avg,

    MIN(f.MeterSalePrice) AS RecordedPrice_Min,
    MAX(f.MeterSalePrice) AS RecordedPrice_Max

FROM gold.Fact_DLD_Transactions f
JOIN gold.DimTransactionGroup tg
    ON f.TransactionGroupKey = tg.TransactionGroupKey
JOIN gold.DimProcedure p
    ON f.ProcedureKey = p.ProcedureKey

WHERE
    f.MeterSalePrice IS NOT NULL
    AND f.ActualWorth IS NOT NULL
    AND f.ProcedureArea > 0

GROUP BY
    tg.TransactionGroupEN,
    p.ProcedureNameEN

ORDER BY
    tg.TransactionGroupEN,
    EligibleRows DESC;


-- ------------------------------------------------------------
-- 6. Top extreme values for investigation
-- Not automatically classified as errors.
-- ------------------------------------------------------------

PRINT '6. Largest Recorded Values';

SELECT TOP (30)
    f.TransactionID,
    d.FullDate,
    tg.TransactionGroupEN,
    p.ProcedureNameEN,
    a.AreaNameEN,
    pt.PropertyTypeEN,
    pt.PropertySubTypeEN,
    f.ActualWorth,
    f.ProcedureArea,
    f.MeterSalePrice,
    f.RentValue,
    f.MeterRentPrice

FROM gold.Fact_DLD_Transactions f
JOIN gold.DimDate d
    ON f.DateKey = d.DateKey
JOIN gold.DimTransactionGroup tg
    ON f.TransactionGroupKey = tg.TransactionGroupKey
JOIN gold.DimProcedure p
    ON f.ProcedureKey = p.ProcedureKey
JOIN gold.DimArea a
    ON f.AreaKey = a.AreaKey
JOIN gold.DimPropertyType pt
    ON f.PropertyTypeKey = pt.PropertyTypeKey

ORDER BY
    f.ActualWorth DESC;


-- ------------------------------------------------------------
-- 7. Largest recorded areas
-- ------------------------------------------------------------

PRINT '7. Largest Recorded Areas';

SELECT TOP (30)
    f.TransactionID,
    d.FullDate,
    tg.TransactionGroupEN,
    p.ProcedureNameEN,
    a.AreaNameEN,
    pt.PropertyTypeEN,
    pt.PropertySubTypeEN,
    f.ProcedureArea,
    f.ActualWorth,
    f.MeterSalePrice

FROM gold.Fact_DLD_Transactions f
JOIN gold.DimDate d
    ON f.DateKey = d.DateKey
JOIN gold.DimTransactionGroup tg
    ON f.TransactionGroupKey = tg.TransactionGroupKey
JOIN gold.DimProcedure p
    ON f.ProcedureKey = p.ProcedureKey
JOIN gold.DimArea a
    ON f.AreaKey = a.AreaKey
JOIN gold.DimPropertyType pt
    ON f.PropertyTypeKey = pt.PropertyTypeKey

ORDER BY
    f.ProcedureArea DESC;
go
