/*
    00_data_quality_checks.sql
    Kontrola jakości danych na tabelach stagingowych przed zasileniem modelu docelowego.
    Środowisko: Microsoft SQL Server (T-SQL).
*/

-- 1. Liczebność i unikalność identyfikatorów w źródle
SELECT
    COUNT(*) AS Rows_Total,
    COUNT(DISTINCT Product_ID) AS Unique_Product_ID
FROM dbo.staging_products;

SELECT
    COUNT(*) AS Rows_Total,
    COUNT(DISTINCT Customer_ID) AS Unique_Customer_ID
FROM dbo.staging_customers;

SELECT
    COUNT(*) AS Rows_Total,
    COUNT(DISTINCT Order_ID) AS Unique_Order_ID
FROM dbo.staging_sales;

-- 2. Niedopasowane identyfikatory kluczy obcych (integralność referencyjna)
SELECT COUNT(*) AS Missing_Products
FROM dbo.staging_sales s
LEFT JOIN dbo.staging_products p ON s.Product_ID = p.Product_ID
WHERE p.Product_ID IS NULL;

SELECT COUNT(*) AS Missing_Customers
FROM dbo.staging_sales s
LEFT JOIN dbo.staging_customers c ON s.Customer_ID = c.Customer_ID
WHERE c.Customer_ID IS NULL;

-- 3. Klienci w bazie bez żadnego zamówienia w okresie analizy (nieaktywni klienci)
--    Oczekiwane wg raportu: 86 nieaktywnych klientów (39 914 z zamówieniem na 40 000 w tabeli).
SELECT COUNT(*) AS Inactive_Customers
FROM dbo.staging_customers c
LEFT JOIN dbo.staging_sales s ON c.Customer_ID = s.Customer_ID
WHERE s.Customer_ID IS NULL;

-- 4. Brakujące pola opisowe produktów
SELECT
    SUM(CASE WHEN Product_ID IS NULL OR LTRIM(RTRIM(Product_ID)) = '' THEN 1 ELSE 0 END) AS Missing_Product_ID,
    SUM(CASE WHEN Product_Name IS NULL OR LTRIM(RTRIM(Product_Name)) = '' THEN 1 ELSE 0 END) AS Missing_Product_Name,
    SUM(CASE WHEN Category IS NULL OR LTRIM(RTRIM(Category)) = '' THEN 1 ELSE 0 END) AS Missing_Category,
    SUM(CASE WHEN Brand IS NULL OR LTRIM(RTRIM(Brand)) = '' THEN 1 ELSE 0 END) AS Missing_Brand
FROM dbo.staging_products;

-- 5. Braki w kluczowych kolumnach sprzedaży oraz w kolumnie Rating
--    Oczekiwane wg raportu: 129 970 braków w Rating (ok. 52,0% zamówień).
SELECT
    COUNT(*) AS Total_Orders,
    SUM(CASE WHEN Order_Date IS NULL OR LTRIM(RTRIM(Order_Date)) = '' THEN 1 ELSE 0 END) AS Missing_Order_Date,
    SUM(CASE WHEN Total_Amount IS NULL OR LTRIM(RTRIM(Total_Amount)) = '' THEN 1 ELSE 0 END) AS Missing_Total_Amount,
    SUM(CASE WHEN Rating IS NULL OR LTRIM(RTRIM(Rating)) = '' THEN 1 ELSE 0 END) AS Missing_Rating,
    CAST(
        100.0 * SUM(CASE WHEN Rating IS NULL OR LTRIM(RTRIM(Rating)) = '' THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(5,2)
    ) AS Missing_Rating_Percent,
    SUM(CASE WHEN Review_Text IS NULL OR LTRIM(RTRIM(Review_Text)) = '' THEN 1 ELSE 0 END) AS Missing_Review_Text
FROM dbo.staging_sales;

-- 6. Sprawdzenie możliwości konwersji z tekstu na liczbę i datę
SELECT
    COUNT(*) AS Total_Rows,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(12,2), Original_Price) IS NULL
                 AND Original_Price IS NOT NULL AND LTRIM(RTRIM(Original_Price)) <> ''
             THEN 1 ELSE 0 END) AS Invalid_Original_Price,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(5,2), Discount_Percent) IS NULL
                 AND Discount_Percent IS NOT NULL AND LTRIM(RTRIM(Discount_Percent)) <> ''
             THEN 1 ELSE 0 END) AS Invalid_Discount_Percent,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(12,2), Selling_Price) IS NULL
                 AND Selling_Price IS NOT NULL AND LTRIM(RTRIM(Selling_Price)) <> ''
             THEN 1 ELSE 0 END) AS Invalid_Selling_Price
FROM dbo.staging_products;

SELECT
    COUNT(*) AS Total_Rows,
    SUM(CASE WHEN TRY_CONVERT(INT, Age) IS NULL
                 AND Age IS NOT NULL AND LTRIM(RTRIM(Age)) <> '' THEN 1 ELSE 0 END) AS Invalid_Age,
    SUM(CASE WHEN TRY_CONVERT(DATE, Date_of_Birth) IS NULL
                 AND Date_of_Birth IS NOT NULL AND LTRIM(RTRIM(Date_of_Birth)) <> '' THEN 1 ELSE 0 END) AS Invalid_Birth_Date,
    SUM(CASE WHEN TRY_CONVERT(DATE, Registration_Date) IS NULL
                 AND Registration_Date IS NOT NULL AND LTRIM(RTRIM(Registration_Date)) <> '' THEN 1 ELSE 0 END) AS Invalid_Registration_Date
FROM dbo.staging_customers;

SELECT
    COUNT(*) AS Total_Rows,
    SUM(CASE WHEN TRY_CONVERT(DATE, Order_Date) IS NULL
                 AND Order_Date IS NOT NULL AND LTRIM(RTRIM(Order_Date)) <> '' THEN 1 ELSE 0 END) AS Invalid_Order_Date,
    SUM(CASE WHEN TRY_CONVERT(TIME, Order_Time) IS NULL
                 AND Order_Time IS NOT NULL AND LTRIM(RTRIM(Order_Time)) <> '' THEN 1 ELSE 0 END) AS Invalid_Order_Time,
    SUM(CASE WHEN TRY_CONVERT(DATE, Delivery_Date) IS NULL
                 AND Delivery_Date IS NOT NULL AND LTRIM(RTRIM(Delivery_Date)) <> '' THEN 1 ELSE 0 END) AS Invalid_Delivery_Date,
    SUM(CASE WHEN TRY_CONVERT(INT, Quantity) IS NULL
                 AND Quantity IS NOT NULL AND LTRIM(RTRIM(Quantity)) <> '' THEN 1 ELSE 0 END) AS Invalid_Quantity,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(12,2), Unit_Price) IS NULL
                 AND Unit_Price IS NOT NULL AND LTRIM(RTRIM(Unit_Price)) <> '' THEN 1 ELSE 0 END) AS Invalid_Unit_Price,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(14,2), Order_Value) IS NULL
                 AND Order_Value IS NOT NULL AND LTRIM(RTRIM(Order_Value)) <> '' THEN 1 ELSE 0 END) AS Invalid_Order_Value,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(14,2), Total_Amount) IS NULL
                 AND Total_Amount IS NOT NULL AND LTRIM(RTRIM(Total_Amount)) <> '' THEN 1 ELSE 0 END) AS Invalid_Total_Amount,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(4,2), Rating) IS NULL
                 AND Rating IS NOT NULL AND LTRIM(RTRIM(Rating)) <> '' THEN 1 ELSE 0 END) AS Invalid_Rating
FROM dbo.staging_sales;

-- 7. Kontrole reguł biznesowych i zakresów wartości (Sales i Products)
SELECT
    SUM(CASE WHEN TRY_CONVERT(DATE, Delivery_Date) < TRY_CONVERT(DATE, Order_Date)
             THEN 1 ELSE 0 END) AS Delivery_Before_Order,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(4,2), Rating) IS NOT NULL
                 AND (TRY_CONVERT(DECIMAL(4,2), Rating) < 1 OR TRY_CONVERT(DECIMAL(4,2), Rating) > 5)
             THEN 1 ELSE 0 END) AS Rating_Out_Of_Range,
    SUM(CASE WHEN TRY_CONVERT(INT, Quantity) <= 0
             THEN 1 ELSE 0 END) AS Non_Positive_Quantity,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(12,2), Unit_Price) <= 0
             THEN 1 ELSE 0 END) AS Non_Positive_Unit_Price,
    MIN(TRY_CONVERT(DECIMAL(14,2), Total_Amount)) AS Min_Total_Amount,
    MAX(TRY_CONVERT(DECIMAL(14,2), Total_Amount)) AS Max_Total_Amount
FROM dbo.staging_sales;

SELECT
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(12,2), Original_Price) <= 0
             THEN 1 ELSE 0 END) AS Non_Positive_Original_Price,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(12,2), Selling_Price) <= 0
             THEN 1 ELSE 0 END) AS Non_Positive_Selling_Price,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(5,2), Discount_Percent) < 0
                 OR TRY_CONVERT(DECIMAL(5,2), Discount_Percent) > 100
             THEN 1 ELSE 0 END) AS Discount_Percent_Out_Of_Range,
    MIN(TRY_CONVERT(DECIMAL(5,2), Discount_Percent)) AS Min_Discount_Percent,
    MAX(TRY_CONVERT(DECIMAL(5,2), Discount_Percent)) AS Max_Discount_Percent
FROM dbo.staging_products;

-- 8. Nietypowe wartości: zamówienia z ujemną wartością Total_Amount
--    Oczekiwane wg raportu: 5 rekordów, wszystkie z kuponem DIWALI100.
SELECT
    Order_ID,
    Order_Date,
    Coupon_Code,
    TRY_CONVERT(DECIMAL(14,2), Total_Amount) AS Total_Amount,
    Order_Status
FROM dbo.staging_sales
WHERE TRY_CONVERT(DECIMAL(14,2), Total_Amount) < 0
ORDER BY TRY_CONVERT(DECIMAL(14,2), Total_Amount);

-- 9. Statusy zamówień oraz zakres dat
SELECT
    Order_Status,
    COUNT(*) AS Orders,
    SUM(TRY_CONVERT(DECIMAL(14,2), Total_Amount)) AS Total_Amount
FROM dbo.staging_sales
GROUP BY Order_Status
ORDER BY Orders DESC;

SELECT
    MIN(TRY_CONVERT(DATE, Order_Date)) AS First_Order,
    MAX(TRY_CONVERT(DATE, Order_Date)) AS Last_Order
FROM dbo.staging_sales;

-- 10. Sprawdzenie zgodności Quantity * Unit_Price z Order_Value
SELECT COUNT(*) AS Different_Order_Values
FROM dbo.staging_sales
WHERE ABS(
    TRY_CONVERT(DECIMAL(14,2), Order_Value)
    - TRY_CONVERT(DECIMAL(14,2), Quantity) * TRY_CONVERT(DECIMAL(14,2), Unit_Price)
) > 0.01;
