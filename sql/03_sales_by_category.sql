/* =====================================================================
   03_sales_by_category.sql
   ---------------------------------------------------------------------
   Purpose : Sales broken down by product category, following the product
             hierarchy line item -> product -> subcategory -> category.
   Tables  : Sales.SalesOrderDetail (one row per order LINE)
             Production.Product
             Production.ProductSubcategory
             Production.ProductCategory
   Database: AdventureWorks2025 (OLTP sample)
   Date    : 2026-12-08

   THE HEADER/DETAIL TRAP (read this first)
   ---------------------------------------------------------------------
   Revenue is stored at two levels:
     Sales.SalesOrderHeader.SubTotal   -> one value per ORDER
     Sales.SalesOrderDetail.LineTotal  -> one value per LINE ITEM
   If you join header to detail and then SUM(h.SubTotal), each order's
   subtotal repeats on every one of its lines. A 5-line order gets
   counted 5 times and the total comes out inflated.
   RULE: sum a measure at the level (grain) where it is stored.
   Product/category questions live at the line level, so use LineTotal.
   ===================================================================== */

USE AdventureWorks2025;
GO


/* ---------------------------------------------------------------------
   Query 6: Sales by product category (four-table join)
   ---------------------------------------------------------------------
   Why start from SalesOrderDetail? Products only exist at the line level.
   One order can contain bikes AND clothing, so the header can't be split
   by category.
   Each join below is many-to-one (many lines -> one product, many
   products -> one subcategory, ...), so no rows get duplicated.
   --------------------------------------------------------------------- */
SELECT c.Name AS Category,
       COUNT(DISTINCT p.ProductID) AS ProductsSold,  -- DISTINCT: count each product once, not once per sale line
       SUM(d.OrderQty)             AS Units,
       CAST(SUM(d.LineTotal) AS decimal(14,0)) AS LineTotal
FROM Sales.SalesOrderDetail d                        -- start at the line-item level (where products live)
JOIN Production.Product p                            -- each line -> its product
  ON p.ProductID = d.ProductID
JOIN Production.ProductSubcategory sc                -- each product -> its subcategory
  ON sc.ProductSubcategoryID = p.ProductSubcategoryID   -- NOTE: 209 products have NULL here; an inner
                                                        -- join would drop their sales (see check below)
JOIN Production.ProductCategory c                    -- each subcategory -> its category
  ON c.ProductCategoryID = sc.ProductCategoryID
GROUP BY c.Name
ORDER BY LineTotal DESC;

/* Expected (2026-12-08):
     Category     ProductsSold  Units   LineTotal
     Bikes             97       90,268  94,651,173   (about 86% of revenue)
     Components       111       49,044  11,802,593
     Clothing          34       73,670   2,120,543
     Accessories       24       61,932   1,272,073
   Sum = 109,846,382, which matches the header SubTotal in 02_sales_overview.sql
   (1 dollar apart from rounding each row). So the inner joins dropped nothing:
   the 209 products with no subcategory (bike parts) never appear on sales orders.
   If this total had come up short, switch the joins to LEFT JOIN to find the missing rows.
*/


/* ---------------------------------------------------------------------
   Practice exercise
   ---------------------------------------------------------------------
   Change Query 6 to group by SUBCATEGORY within category
   (add sc.Name to SELECT and GROUP BY). Which bike subcategory earns the most?
   --------------------------------------------------------------------- */
