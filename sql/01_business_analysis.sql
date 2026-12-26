/*
    01_business_analysis.sql
    Zapytania analityczne na modelu relacyjnym (dbo.Sales, dbo.Customers, dbo.Products).
    Środowisko: Microsoft SQL Server (T-SQL).
    Wszystkie polecenia zakończone średnikiem — plik można uruchomić w całości naraz.
*/

-- 1. Wartość zamówień, liczba zamówień i AOV według kategorii
SELECT
    p.Category,
    SUM(s.Total_Amount) AS Total_Revenue,
    COUNT(DISTINCT s.Order_ID) AS Orders,
    CAST(
        SUM(s.Total_Amount) / NULLIF(COUNT(DISTINCT s.Order_ID), 0)
        AS DECIMAL(14,2)
    ) AS AOV
FROM dbo.Sales s
JOIN dbo.Products p ON p.Product_ID = s.Product_ID
GROUP BY p.Category
ORDER BY Total_Revenue DESC;

-- 2. TOP 10 klientów według wartości zamówień
SELECT TOP (10)
    c.Customer_ID,
    c.Customer_Name,
    c.Customer_Tier,
    COUNT(DISTINCT s.Order_ID) AS Orders,
    SUM(s.Total_Amount) AS Total_Revenue
FROM dbo.Customers c
JOIN dbo.Sales s ON s.Customer_ID = c.Customer_ID
GROUP BY c.Customer_ID, c.Customer_Name, c.Customer_Tier
ORDER BY Total_Revenue DESC;

-- 3. Wartość zamówień według segmentu klienta
SELECT
    c.Customer_Tier,
    COUNT(DISTINCT c.Customer_ID) AS Customers_With_Orders,
    COUNT(DISTINCT s.Order_ID) AS Orders,
    SUM(s.Total_Amount) AS Total_Revenue
FROM dbo.Customers c
JOIN dbo.Sales s ON s.Customer_ID = c.Customer_ID
GROUP BY c.Customer_Tier
ORDER BY Total_Revenue DESC;

-- 4. Podział na statusy zamówień (ważne dla interpretacji "przychodu")
SELECT
    s.Order_Status,
    COUNT(DISTINCT s.Order_ID) AS Orders,
    SUM(s.Total_Amount) AS Total_Revenue
FROM dbo.Sales s
GROUP BY s.Order_Status
ORDER BY Total_Revenue DESC;

-- 5. Częstość wykorzystania poszczególnych kuponów
SELECT
    CASE
        WHEN s.Coupon_Code IS NULL OR LTRIM(RTRIM(s.Coupon_Code)) = ''
            THEN '(bez kuponu)'
        ELSE s.Coupon_Code
    END AS Coupon,
    COUNT(DISTINCT s.Order_ID) AS Orders,
    SUM(s.Total_Amount) AS Total_Revenue,
    CAST(
        SUM(s.Total_Amount) / NULLIF(COUNT(DISTINCT s.Order_ID), 0)
        AS DECIMAL(14,2)
    ) AS AOV
FROM dbo.Sales s
GROUP BY
    CASE
        WHEN s.Coupon_Code IS NULL OR LTRIM(RTRIM(s.Coupon_Code)) = ''
            THEN '(bez kuponu)'
        ELSE s.Coupon_Code
    END
ORDER BY Orders DESC;

-- 6. TOP 5 klientów wewnątrz każdego stanu (funkcja okienkowa RANK)
WITH StateRanking AS (
    SELECT
        c.State,
        c.Customer_ID,
        c.Customer_Name,
        SUM(s.Total_Amount) AS Total_Revenue,
        RANK() OVER (
            PARTITION BY c.State
            ORDER BY SUM(s.Total_Amount) DESC
        ) AS State_Rank
    FROM dbo.Customers c
    JOIN dbo.Sales s ON s.Customer_ID = c.Customer_ID
    GROUP BY c.State, c.Customer_ID, c.Customer_Name
)
SELECT
    State,
    State_Rank,
    Customer_ID,
    Customer_Name,
    Total_Revenue
FROM StateRanking
WHERE State_Rank <= 5
ORDER BY State, State_Rank, Total_Revenue DESC;

-- 7. Data pierwszego zamówienia klienta — liczba klientów według miesiąca
--    To data pierwszego zamówienia W OBRĘBIE danych, nie pewny początek relacji.
SELECT
    YEAR(First_Order_Date) AS First_Order_Year,
    MONTH(First_Order_Date) AS First_Order_Month,
    COUNT(Customer_ID) AS New_Customers
FROM (
    SELECT
        Customer_ID,
        MIN(Order_Date) AS First_Order_Date
    FROM dbo.Sales
    GROUP BY Customer_ID
) AS FirstOrders
GROUP BY YEAR(First_Order_Date), MONTH(First_Order_Date)
ORDER BY First_Order_Year, First_Order_Month;

-- 8. MoM Growth — zmiana procentowa przychodu miesiąc do miesiąca
--    Sprawdzenie ciągłości miesięcy (DATEDIFF = 1) oraz jednokrotne wyliczenie LAG().
WITH MonthlyRevenue AS (
    SELECT
        DATEFROMPARTS(YEAR(Order_Date), MONTH(Order_Date), 1) AS Month_Start,
        SUM(Total_Amount) AS Revenue
    FROM dbo.Sales
    GROUP BY DATEFROMPARTS(YEAR(Order_Date), MONTH(Order_Date), 1)
),
PreviousMonth AS (
    SELECT
        Month_Start,
        Revenue,
        LAG(Month_Start) OVER (ORDER BY Month_Start) AS Previous_Month_Start,
        LAG(Revenue) OVER (ORDER BY Month_Start) AS Previous_Revenue
    FROM MonthlyRevenue
)
SELECT
    Month_Start,
    Revenue,
    Previous_Revenue,
    CASE
        WHEN DATEDIFF(MONTH, Previous_Month_Start, Month_Start) = 1
            THEN CAST(
                100.0 * (Revenue - Previous_Revenue) / NULLIF(Previous_Revenue, 0)
                AS DECIMAL(10,2)
            )
    END AS MoM_Percent
FROM PreviousMonth
ORDER BY Month_Start;

-- 9. Produkty ze średnią oceną poniżej średniej ważonej swojej kategorii (min. 10 ocen)
WITH ProductRatings AS (
    SELECT
        p.Product_ID,
        p.Product_Name,
        p.Category,
        COUNT(s.Rating) AS Rating_Count,
        CAST(AVG(1.0 * s.Rating) AS DECIMAL(4,2)) AS Avg_Product_Rating
    FROM dbo.Products p
    JOIN dbo.Sales s ON s.Product_ID = p.Product_ID
    WHERE s.Rating IS NOT NULL
    GROUP BY p.Product_ID, p.Product_Name, p.Category
    HAVING COUNT(s.Rating) >= 10
),
CategoryRatings AS (
    SELECT
        p.Category,
        CAST(AVG(1.0 * s.Rating) AS DECIMAL(4,2)) AS Avg_Category_Rating
    FROM dbo.Products p
    JOIN dbo.Sales s ON s.Product_ID = p.Product_ID
    WHERE s.Rating IS NOT NULL
    GROUP BY p.Category
)
SELECT
    pr.Product_ID,
    pr.Product_Name,
    pr.Category,
    pr.Rating_Count,
    pr.Avg_Product_Rating,
    cr.Avg_Category_Rating
FROM ProductRatings pr
JOIN CategoryRatings cr ON cr.Category = pr.Category
WHERE pr.Avg_Product_Rating < cr.Avg_Category_Rating
ORDER BY pr.Avg_Product_Rating ASC, pr.Rating_Count DESC;