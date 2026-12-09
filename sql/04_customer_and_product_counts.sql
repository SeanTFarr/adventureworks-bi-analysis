/* =====================================================================
   04_customer_and_product_counts.sql
   ---------------------------------------------------------------------
   Purpose : Count customers by type (store vs individual) and profile the
             product list. Shows two useful patterns:
               - the same query written with and without a CTE
               - SUM(CASE WHEN ...) as SQL's version of Excel COUNTIF
   Tables  : Sales.Customer, Production.Product
   Database: AdventureWorks2025 (OLTP sample)
   Date    : 2026-12-08
   ===================================================================== */

USE AdventureWorks2025;
GO


/* ---------------------------------------------------------------------
   Query 7a: Store vs individual customers (original version)
   ---------------------------------------------------------------------
   A customer with a StoreID belongs to a reseller; one without a StoreID
   is an individual (online) buyer.
   Use IS NULL / IS NOT NULL, never = NULL or <> NULL: NULL means
   "unknown", and comparing anything to unknown is never true.
   The CASE has to be written twice because GROUP BY runs BEFORE SELECT,
   so the alias CustType doesn't exist yet when grouping happens.
   --------------------------------------------------------------------- */
SELECT CASE WHEN StoreID IS NOT NULL THEN 'Store' ELSE 'Individual' END AS CustType,
       COUNT(*) AS Customers
FROM Sales.Customer
GROUP BY CASE WHEN StoreID IS NOT NULL THEN 'Store' ELSE 'Individual' END;   -- repeated CASE


/* ---------------------------------------------------------------------
   Query 7b: Same thing with a CTE (Common Table Expression)
   ---------------------------------------------------------------------
   WITH ... AS ( ) defines a named, temporary result that exists only for
   this one statement, like a helper sheet in Excel that a pivot table
   reads from.
   Inside the CTE, the CASE becomes an ordinary column called CustType.
   By the time the main query runs, that column already exists, so
   GROUP BY CustType works with no repeated CASE.
   Speed: usually the same as 7a (SQL Server expands the CTE into the main
   query). The benefit is readability, plus you only edit the logic in one place.
   Gotcha: if another statement comes before WITH in the same batch, that
   statement must end with a semicolon (hence people writing ;WITH).
   --------------------------------------------------------------------- */
WITH CustomerTypes AS (                                 -- Step 1: label every customer
    SELECT CustomerID,                                  -- kept so you can check rows if needed
           CASE WHEN StoreID IS NOT NULL
                THEN 'Store'                            -- linked to a store = reseller
                ELSE 'Individual'                       -- no store = online individual buyer
           END AS CustType
    FROM Sales.Customer
)
SELECT CustType,                                        -- Step 2: count by the label
       COUNT(*) AS Customers
FROM CustomerTypes                                      -- read from the CTE, not Sales.Customer
GROUP BY CustType;                                      -- group by the alias. No repeated CASE.

/* Expected for both 7a and 7b (2026-12-08):
     Store        1,336
     Individual  18,484
   Note: Sales.Store has only 701 rows, yet 1,336 customers are "Store".
   Customers with BOTH StoreID and PersonID are contact people at a store.

   Practice exercise: change the CASE in 7b to split "Store" into
   "Store" (StoreID only) and "Store contact" (StoreID AND PersonID).
*/


/* ---------------------------------------------------------------------
   Query 8: Product counts with conditional sums
   ---------------------------------------------------------------------
   SUM(CASE WHEN <condition> THEN 1 ELSE 0 END) works like Excel COUNTIF:
   each row scores 1 if it meets the condition, 0 if not, and the SUM
   counts the matches. This gets several different counts in ONE pass
   over the table, with no WHERE clause needed.
   --------------------------------------------------------------------- */
SELECT COUNT(*) AS Products,                                              -- all products
       SUM(CAST(FinishedGoodsFlag AS int)) AS FinishedGoods,              -- bit can't be SUMmed directly, so cast to int
       SUM(CASE WHEN ProductSubcategoryID IS NULL THEN 1 ELSE 0 END) AS NoSubcategory,  -- mostly parts used to build bikes
       SUM(CASE WHEN SellEndDate IS NOT NULL THEN 1 ELSE 0 END) AS SellEnded           -- no longer sold
FROM Production.Product;

/* Expected (2026-12-08):
     Products 504 | FinishedGoods 295 | NoSubcategory 209 | SellEnded 98
*/
