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
