# SQL — opis plików

Wszystkie skrypty korzystają z **Microsoft SQL Server / T-SQL** i zostały przetestowane end-to-end w SQL Server 2022 na pełnym zbiorze 250 000 zamówień.

| Plik | Co zawiera | Wymagane / tworzone tabele |
| --- | --- | --- |
| [`00_schema_and_load.sql`](00_schema_and_load.sql) | DDL tabel stagingowych, `BULK INSERT` plików CSV, budowa modelu gwiazdy z kluczami PK/FK i indeksami | Tworzy `dbo.staging_*` oraz `dbo.Customers`, `dbo.Products`, `dbo.Calendar`, `dbo.Sales` |
| [`00_data_quality_checks.sql`](00_data_quality_checks.sql) | Kontrole unikalności kluczy, integralności FK, nieaktywnych klientów (86), braków `Rating` (129 970), konwersji typów, zakresów (`Delivery_Date`, `Rating`, `Quantity`, `Unit_Price`, `Discount_Percent`), ujemnych `Total_Amount`, statusów i zgodności `Order_Value` | `dbo.staging_sales`, `dbo.staging_customers`, `dbo.staging_products` |
| [`01_business_analysis.sql`](01_business_analysis.sql) | Kategorie i AOV, TOP 10 klientów, segmenty, statusy, kupony, TOP 5 klientów na stan (`RANK`), pierwsze zamówienia, MoM (`LAG` + kontrola ciągłości miesięcy), produkty poniżej średniej ważonej ocen kategorii (min. 10 ocen) | `dbo.Sales`, `dbo.Customers`, `dbo.Products` |
| [`02_powerbi_validation.sql`](02_powerbi_validation.sql) | Niezależna walidacja KPI, zamówień `Delivered`, miesięcznego MoM oraz miesięcznego AOV względem dashboardu Power BI i raportu PDF | `dbo.Sales` |

## Kolejność uruchomienia

1. Ustaw ścieżkę `@DataDir` w `00_schema_and_load.sql` na katalog zawierający `customers.csv`, `products.csv` i `sales.csv` (w Windows np. `N'C:\data\'`), a następnie uruchom skrypt.
2. Uruchom `00_data_quality_checks.sql`, aby zweryfikować jakość danych w tabelach stagingowych.
3. Uruchom `01_business_analysis.sql` oraz `02_powerbi_validation.sql` — każdy plik ma kompletne separatory `;` i można go wykonać w całości naraz.

Dane: Jatin Khandelwal, *Indian E-Commerce Sales Analytics Dataset* (Kaggle).
