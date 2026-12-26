# Dane źródłowe

W analizie wykorzystano **Indian E-Commerce Sales Analytics Dataset**, autor **Jatin Khandelwal**, dostępny na Kaggle.

Pliki: `sales.csv`, `customers.csv`, `products.csv`. Wielkości źródła: 250 000, 40 000 i 2 000 rekordów.

Surowych CSV nie zamieszczono w repozytorium — pobierz je bezpośrednio ze strony źródłowej i sprawdź aktualne warunki użycia. Zbiór ma charakter syntetyczny, a zawarte w nim dane o klientach nie reprezentują rzeczywistych kontrahentów.

**Schemat gwiazdy:** `Sales` (fakty) — relacje `1:*` po `Customer_ID`, `Product_ID` i `Order_Date` do wymiarów `Customers`, `Products` oraz `Calendar`.
