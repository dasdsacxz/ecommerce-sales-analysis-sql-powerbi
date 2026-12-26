/*
    00_schema_and_load.sql
    Tworzenie tabel stagingowych, import plików CSV z Kaggle oraz zasilenie
    modelu gwiazdy (dbo.Customers, dbo.Products, dbo.Calendar, dbo.Sales).

    Środowisko: Microsoft SQL Server (T-SQL, SQL Server 2017+).
    Przed uruchomieniem ustaw ścieżkę @DataDir na katalog zawierający pliki:
      - customers.csv
      - products.csv
      - sales.csv
*/

SET NOCOUNT ON;
GO

-- ============================================================================
-- 1. Tabele stagingowe (wszystkie kolumny jako tekst do kontroli jakości)
-- ============================================================================
DROP TABLE IF EXISTS dbo.staging_sales;
DROP TABLE IF EXISTS dbo.staging_customers;
DROP TABLE IF EXISTS dbo.staging_products;
GO

CREATE TABLE dbo.staging_customers (
    Customer_ID       NVARCHAR(50)  NULL,
    Customer_Name     NVARCHAR(100) NULL,
    Gender            NVARCHAR(30)  NULL,
    Age               NVARCHAR(20)  NULL,
    Age_Group         NVARCHAR(30)  NULL,
    Date_of_Birth     NVARCHAR(30)  NULL,
    Email             NVARCHAR(150) NULL,
    Phone             NVARCHAR(50)  NULL,
    City              NVARCHAR(100) NULL,
    State             NVARCHAR(100) NULL,
    Pincode           NVARCHAR(30)  NULL,
    Registration_Date NVARCHAR(30)  NULL,
    Customer_Tier     NVARCHAR(30)  NULL,
    Total_Orders      NVARCHAR(30)  NULL,
    Total_Spent       NVARCHAR(50)  NULL
);

CREATE TABLE dbo.staging_products (
    Product_ID       NVARCHAR(50)  NULL,
    Product_Name     NVARCHAR(150) NULL,
    Category         NVARCHAR(100) NULL,
    Brand            NVARCHAR(100) NULL,
    Original_Price   NVARCHAR(50)  NULL,
    Discount_Percent NVARCHAR(30)  NULL,
    Discount_Amount  NVARCHAR(50)  NULL,
    Selling_Price    NVARCHAR(50)  NULL,
    Stock_Quantity   NVARCHAR(30)  NULL,
    Weight_kg        NVARCHAR(30)  NULL,
    Avg_Rating       NVARCHAR(30)  NULL,
    Total_Reviews    NVARCHAR(30)  NULL
);

CREATE TABLE dbo.staging_sales (
    Order_ID           NVARCHAR(50)  NULL,
    Customer_ID        NVARCHAR(50)  NULL,
    Product_ID         NVARCHAR(50)  NULL,
    Order_Date         NVARCHAR(30)  NULL,
    Order_Time         NVARCHAR(30)  NULL,
    Delivery_Date      NVARCHAR(30)  NULL,
    Quantity           NVARCHAR(30)  NULL,
    Unit_Price         NVARCHAR(50)  NULL,
    Order_Value        NVARCHAR(50)  NULL,
    Shipping_Cost      NVARCHAR(50)  NULL,
    Coupon_Code        NVARCHAR(50)  NULL,
    Coupon_Discount    NVARCHAR(50)  NULL,
    Total_Amount       NVARCHAR(50)  NULL,
    Payment_Mode       NVARCHAR(50)  NULL,
    Order_Status       NVARCHAR(50)  NULL,
    Rating             NVARCHAR(30)  NULL,
    Review_Text        NVARCHAR(255) NULL,
    City               NVARCHAR(100) NULL,
    State              NVARCHAR(100) NULL,
    Customer_Age       NVARCHAR(30)  NULL,
    Customer_Age_Group NVARCHAR(30)  NULL
);
GO

-- ============================================================================
-- 2. Import plików CSV do tabel stagingowych (BULK INSERT)
--    W środowisku Windows zmień @DataDir np. na N'C:\data\'
--    (oraz @RowTerminator na N'\r\n', jeśli pliki mają końce linii CRLF).
-- ============================================================================
DECLARE @DataDir        NVARCHAR(400) = N'/data/';
DECLARE @RowTerminator  NVARCHAR(20)  = N'0x0a';
DECLARE @CodepageOption NVARCHAR(40)  = N'';
DECLARE @Sql            NVARCHAR(MAX);

IF EXISTS (SELECT 1 FROM sys.dm_os_host_info WHERE host_platform = N'Windows')
    SET @CodepageOption = N', CODEPAGE = ''65001''';

SET @Sql = N'
BULK INSERT dbo.staging_customers
FROM ''' + @DataDir + N'customers.csv''
WITH (
    FORMAT = ''CSV'',
    FIRSTROW = 2,
    FIELDTERMINATOR = '','',
    ROWTERMINATOR = ''' + @RowTerminator + N'''' + @CodepageOption + N',
    TABLOCK
);

BULK INSERT dbo.staging_products
FROM ''' + @DataDir + N'products.csv''
WITH (
    FORMAT = ''CSV'',
    FIRSTROW = 2,
    FIELDTERMINATOR = '','',
    ROWTERMINATOR = ''' + @RowTerminator + N'''' + @CodepageOption + N',
    TABLOCK
);

BULK INSERT dbo.staging_sales
FROM ''' + @DataDir + N'sales.csv''
WITH (
    FORMAT = ''CSV'',
    FIRSTROW = 2,
    FIELDTERMINATOR = '','',
    ROWTERMINATOR = ''' + @RowTerminator + N'''' + @CodepageOption + N',
    TABLOCK
);';

EXEC sp_executesql @Sql;
GO

-- W tym miejscu można uruchomić 00_data_quality_checks.sql na tabelach stagingowych.

-- ============================================================================
-- 3. Docelowy model gwiazdy (dbo.Customers, dbo.Products, dbo.Calendar, dbo.Sales)
-- ============================================================================
DROP TABLE IF EXISTS dbo.Sales;
DROP TABLE IF EXISTS dbo.Calendar;
DROP TABLE IF EXISTS dbo.Products;
DROP TABLE IF EXISTS dbo.Customers;
GO

CREATE TABLE dbo.Customers (
    Customer_ID       NVARCHAR(20)  NOT NULL,
    Customer_Name     NVARCHAR(100) NOT NULL,
    Gender            NVARCHAR(20)  NULL,
    Age               INT           NULL,
    Age_Group         NVARCHAR(20)  NULL,
    Date_of_Birth     DATE          NULL,
    Email             NVARCHAR(150) NULL,
    Phone             NVARCHAR(30)  NULL,
    City              NVARCHAR(60)  NULL,
    State             NVARCHAR(60)  NULL,
    Pincode           NVARCHAR(20)  NULL,
    Registration_Date DATE          NULL,
    Customer_Tier     NVARCHAR(20)  NULL,
    Total_Orders      INT           NULL,
    Total_Spent       DECIMAL(14,2) NULL,
    CONSTRAINT PK_Customers PRIMARY KEY CLUSTERED (Customer_ID)
);

CREATE TABLE dbo.Products (
    Product_ID       NVARCHAR(20)  NOT NULL,
    Product_Name     NVARCHAR(150) NOT NULL,
    Category         NVARCHAR(60)  NOT NULL,
    Brand            NVARCHAR(60)  NULL,
    Original_Price   DECIMAL(12,2) NULL,
    Discount_Percent DECIMAL(5,2)  NULL,
    Discount_Amount  DECIMAL(12,2) NULL,
    Selling_Price    DECIMAL(12,2) NULL,
    Stock_Quantity   INT           NULL,
    Weight_kg        DECIMAL(8,2)  NULL,
    Avg_Rating       DECIMAL(4,2)  NULL,
    Total_Reviews    INT           NULL,
    CONSTRAINT PK_Products PRIMARY KEY CLUSTERED (Product_ID)
);

CREATE TABLE dbo.Calendar (
    [Date]          DATE         NOT NULL,
    [Year]          INT          NOT NULL,
    Month_Number    INT          NOT NULL,
    Month_Name      NVARCHAR(20) NOT NULL,
    Year_Month_Sort INT          NOT NULL,
    CONSTRAINT PK_Calendar PRIMARY KEY CLUSTERED ([Date])
);

CREATE TABLE dbo.Sales (
    Order_ID           NVARCHAR(20)  NOT NULL,
    Customer_ID        NVARCHAR(20)  NOT NULL,
    Product_ID         NVARCHAR(20)  NOT NULL,
    Order_Date         DATE          NOT NULL,
    Order_Time         TIME(0)       NULL,
    Delivery_Date      DATE          NULL,
    Quantity           INT           NOT NULL,
    Unit_Price         DECIMAL(12,2) NOT NULL,
    Order_Value        DECIMAL(14,2) NOT NULL,
    Shipping_Cost      DECIMAL(10,2) NULL,
    Coupon_Code        NVARCHAR(30)  NULL,
    Coupon_Discount    DECIMAL(12,2) NULL,
    Total_Amount       DECIMAL(14,2) NOT NULL,
    Payment_Mode       NVARCHAR(30)  NULL,
    Order_Status       NVARCHAR(30)  NOT NULL,
    Rating             TINYINT       NULL,
    Review_Text        NVARCHAR(255) NULL,
    City               NVARCHAR(60)  NULL,
    State              NVARCHAR(60)  NULL,
    Customer_Age       INT           NULL,
    Customer_Age_Group NVARCHAR(20)  NULL,
    CONSTRAINT PK_Sales PRIMARY KEY CLUSTERED (Order_ID),
    CONSTRAINT FK_Sales_Customers FOREIGN KEY (Customer_ID) REFERENCES dbo.Customers (Customer_ID),
    CONSTRAINT FK_Sales_Products  FOREIGN KEY (Product_ID)  REFERENCES dbo.Products (Product_ID),
    CONSTRAINT FK_Sales_Calendar  FOREIGN KEY (Order_Date)  REFERENCES dbo.Calendar ([Date])
);
GO

-- ============================================================================
-- 4. Zasilenie tabel docelowych ze stagingu
-- ============================================================================
INSERT INTO dbo.Customers (
    Customer_ID, Customer_Name, Gender, Age, Age_Group, Date_of_Birth,
    Email, Phone, City, State, Pincode, Registration_Date,
    Customer_Tier, Total_Orders, Total_Spent
)
SELECT
    LTRIM(RTRIM(Customer_ID)),
    LTRIM(RTRIM(Customer_Name)),
    NULLIF(LTRIM(RTRIM(Gender)), ''),
    TRY_CONVERT(INT, Age),
    NULLIF(LTRIM(RTRIM(Age_Group)), ''),
    TRY_CONVERT(DATE, Date_of_Birth),
    NULLIF(LTRIM(RTRIM(Email)), ''),
    NULLIF(LTRIM(RTRIM(Phone)), ''),
    NULLIF(LTRIM(RTRIM(City)), ''),
    NULLIF(LTRIM(RTRIM(State)), ''),
    NULLIF(LTRIM(RTRIM(Pincode)), ''),
    TRY_CONVERT(DATE, Registration_Date),
    NULLIF(LTRIM(RTRIM(Customer_Tier)), ''),
    TRY_CONVERT(INT, Total_Orders),
    TRY_CONVERT(DECIMAL(14,2), Total_Spent)
FROM dbo.staging_customers;

INSERT INTO dbo.Products (
    Product_ID, Product_Name, Category, Brand, Original_Price,
    Discount_Percent, Discount_Amount, Selling_Price, Stock_Quantity,
    Weight_kg, Avg_Rating, Total_Reviews
)
SELECT
    LTRIM(RTRIM(Product_ID)),
    LTRIM(RTRIM(Product_Name)),
    LTRIM(RTRIM(Category)),
    NULLIF(LTRIM(RTRIM(Brand)), ''),
    TRY_CONVERT(DECIMAL(12,2), Original_Price),
    TRY_CONVERT(DECIMAL(5,2), Discount_Percent),
    TRY_CONVERT(DECIMAL(12,2), Discount_Amount),
    TRY_CONVERT(DECIMAL(12,2), Selling_Price),
    TRY_CONVERT(INT, Stock_Quantity),
    TRY_CONVERT(DECIMAL(8,2), Weight_kg),
    TRY_CONVERT(DECIMAL(4,2), Avg_Rating),
    TRY_CONVERT(INT, Total_Reviews)
FROM dbo.staging_products;

-- Zasilenie wymiaru dbo.Calendar dokładnie dla zakresu dat występujących w Sales
DECLARE @MinDate DATE;
DECLARE @MaxDate DATE;

SELECT
    @MinDate = MIN(TRY_CONVERT(DATE, Order_Date)),
    @MaxDate = MAX(TRY_CONVERT(DATE, Order_Date))
FROM dbo.staging_sales;

WITH DateSeries AS (
    SELECT @MinDate AS Calendar_Date
    UNION ALL
    SELECT DATEADD(DAY, 1, Calendar_Date)
    FROM DateSeries
    WHERE Calendar_Date < @MaxDate
)
INSERT INTO dbo.Calendar ([Date], [Year], Month_Number, Month_Name, Year_Month_Sort)
SELECT
    Calendar_Date,
    YEAR(Calendar_Date),
    MONTH(Calendar_Date),
    FORMAT(Calendar_Date, 'MMM yyyy'),
    YEAR(Calendar_Date) * 100 + MONTH(Calendar_Date)
FROM DateSeries
OPTION (MAXRECURSION 0);

INSERT INTO dbo.Sales (
    Order_ID, Customer_ID, Product_ID, Order_Date, Order_Time, Delivery_Date,
    Quantity, Unit_Price, Order_Value, Shipping_Cost, Coupon_Code,
    Coupon_Discount, Total_Amount, Payment_Mode, Order_Status, Rating,
    Review_Text, City, State, Customer_Age, Customer_Age_Group
)
SELECT
    LTRIM(RTRIM(Order_ID)),
    LTRIM(RTRIM(Customer_ID)),
    LTRIM(RTRIM(Product_ID)),
    TRY_CONVERT(DATE, Order_Date),
    TRY_CONVERT(TIME(0), Order_Time),
    TRY_CONVERT(DATE, Delivery_Date),
    TRY_CONVERT(INT, Quantity),
    TRY_CONVERT(DECIMAL(12,2), Unit_Price),
    TRY_CONVERT(DECIMAL(14,2), Order_Value),
    TRY_CONVERT(DECIMAL(10,2), Shipping_Cost),
    NULLIF(LTRIM(RTRIM(Coupon_Code)), ''),
    TRY_CONVERT(DECIMAL(12,2), Coupon_Discount),
    TRY_CONVERT(DECIMAL(14,2), Total_Amount),
    NULLIF(LTRIM(RTRIM(Payment_Mode)), ''),
    LTRIM(RTRIM(Order_Status)),
    TRY_CONVERT(TINYINT, TRY_CONVERT(DECIMAL(4,2), Rating)),
    NULLIF(LTRIM(RTRIM(Review_Text)), ''),
    NULLIF(LTRIM(RTRIM(City)), ''),
    NULLIF(LTRIM(RTRIM(State)), ''),
    TRY_CONVERT(INT, Customer_Age),
    NULLIF(LTRIM(RTRIM(Customer_Age_Group)), '')
FROM dbo.staging_sales;
GO

-- Indeksy na kluczach obcych wspierające zapytania analityczne
CREATE NONCLUSTERED INDEX IX_Sales_Customer_ID ON dbo.Sales (Customer_ID);
CREATE NONCLUSTERED INDEX IX_Sales_Product_ID  ON dbo.Sales (Product_ID);
CREATE NONCLUSTERED INDEX IX_Sales_Order_Date  ON dbo.Sales (Order_Date);
GO

-- Szybkie podsumowanie załadowanych rekordów
SELECT 'Customers' AS Table_Name, COUNT(*) AS Row_Count FROM dbo.Customers
UNION ALL
SELECT 'Products',                COUNT(*)              FROM dbo.Products
UNION ALL
SELECT 'Calendar',                COUNT(*)              FROM dbo.Calendar
UNION ALL
SELECT 'Sales',                   COUNT(*)              FROM dbo.Sales;
GO
