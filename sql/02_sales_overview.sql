/* =====================================================================
   02_sales_overview.sql
   ---------------------------------------------------------------------
   Purpose : High-level picture of sales: overall totals, sales by year
             and channel, a check for partial years, and sales by territory.
   Tables  : Sales.SalesOrderHeader (one row per ORDER)
             Sales.SalesTerritory
   Database: AdventureWorks2025 (OLTP sample)
   Date    : 2026-12-08

   Grain reminder: SalesOrderHeader has ONE row per order, so COUNT(*)
   here counts orders. SubTotal = product sales before tax and freight;
   TotalDue = SubTotal + TaxAmt + Freight.
   ===================================================================== */

USE AdventureWorks2025;
GO


/* ---------------------------------------------------------------------
   Query 2: Overall date range and totals
   ---------------------------------------------------------------------
   The first thing to run on any fact table: how much data, covering
   what dates? No GROUP BY, so the aggregates cover the whole table and
   return one row.
   --------------------------------------------------------------------- */
SELECT MIN(OrderDate) AS FirstOrder,
       MAX(OrderDate) AS LastOrder,
       COUNT(*)       AS Orders,                            -- one header row = one order
       CAST(SUM(SubTotal) AS decimal(14,0)) AS SubTotal,    -- CAST only tidies the output (no cents)
       CAST(SUM(TotalDue) AS decimal(14,0)) AS TotalDue
FROM Sales.SalesOrderHeader;

/* Expected (2026-12-08):
     FirstOrder 2022-05-30 | LastOrder 2025-06-29 | Orders 31,465
     SubTotal 109,846,381  | TotalDue 123,216,786
   Use SubTotal 109,846,381 as the CHECK TOTAL for other queries:
   any breakdown of sales should add back up to it.
*/


/* ---------------------------------------------------------------------
   Query 3: Sales by year and channel
   ---------------------------------------------------------------------
   OnlineOrderFlag is a bit column: 1 = internet sale to an individual,
   0 = sale to a reseller (store).
   GROUP BY rule: every SELECT column that isn't inside an aggregate
   must be in the GROUP BY.
   --------------------------------------------------------------------- */
SELECT YEAR(OrderDate) AS Yr,                   -- pull the year out of the date
       CASE OnlineOrderFlag                     -- turn the 1/0 flag into readable labels (like Excel IF)
            WHEN 1 THEN 'Online'
            ELSE 'Reseller'
       END AS Channel,
       COUNT(*) AS Orders,
       CAST(SUM(SubTotal) AS decimal(14,0)) AS SubTotal
FROM Sales.SalesOrderHeader
GROUP BY YEAR(OrderDate),                       -- can't use the alias Yr here: GROUP BY runs before SELECT
         OnlineOrderFlag                        -- grouping by the flag works because each value maps to one label
ORDER BY Yr, Channel;                           -- ORDER BY runs after SELECT, so aliases ARE allowed here

/* Expected (2026-12-08):
     Yr    Channel   Orders  SubTotal
     2022  Online     1,207   3,881,711
     2022  Reseller     485  10,679,341
     2023  Online     2,737   6,372,009
     2023  Reseller   1,093  25,232,912
     2024  Online    12,646  10,781,538
     2024  Reseller   1,598  32,890,352
     2025  Online    11,069   8,323,419
     2025  Reseller     630  11,685,099
   Online has far more orders, but resellers bring in about 73% of revenue.
*/


/* ---------------------------------------------------------------------
   Query 4: First and last order date in each year
   ---------------------------------------------------------------------
   A DATA CHECK, not analysis. Before calling a drop in yearly sales a
   "decline", confirm that each year is complete.
   --------------------------------------------------------------------- */
SELECT YEAR(OrderDate) AS Yr,
       MIN(OrderDate)  AS FirstDay,
       MAX(OrderDate)  AS LastDay
FROM Sales.SalesOrderHeader
GROUP BY YEAR(OrderDate)
ORDER BY Yr;

/* Expected (2026-12-08):
     2022  2022-05-30 to 2022-12-31   <-- partial year (starts end of May)
     2023  2023-01-01 to 2023-12-31
     2024  2024-01-01 to 2024-12-31
     2025  2025-01-01 to 2025-06-29   <-- partial year (ends June)
   Compare matching periods or monthly figures, not 2022/2025 totals against full years.
*/


/* ---------------------------------------------------------------------
   Query 5: Sales by territory
   ---------------------------------------------------------------------
   The header table only stores TerritoryID (a number); the join looks up
   the readable name, like XLOOKUP in Excel.
   Many orders -> one territory (many-to-one), so the join does NOT
   duplicate orders and SUM(h.SubTotal) stays correct.
   --------------------------------------------------------------------- */
SELECT t.[Group] AS Region,                     -- [Group] in brackets: GROUP is a reserved SQL word
       t.Name    AS Territory,
       COUNT(*)  AS Orders,
       CAST(SUM(h.SubTotal) AS decimal(14,0)) AS SubTotal
FROM Sales.SalesOrderHeader h                   -- h = short alias for the header table
JOIN Sales.SalesTerritory t                     -- inner join: drops any order with no territory...
  ON t.TerritoryID = h.TerritoryID              -- ...so check the grand total still matches Query 2
GROUP BY t.[Group], t.Name
ORDER BY SubTotal DESC;                         -- biggest territory first

/* Expected (2026-12-08): 10 territories, adding up to 109,846,381 (matches Query 2,
   so the inner join dropped nothing).
     North America  Southwest       6,224  24,184,610
     North America  Canada          4,067  16,355,770
     North America  Northwest       4,594  16,084,943
     Pacific        Australia       6,843  10,655,336
     North America  Central           385   7,909,009
     North America  Southeast         486   7,879,655
     Europe         United Kingdom  3,219   7,670,721
     Europe         France          2,672   7,251,556
     North America  Northeast         352   6,939,374
     Europe         Germany         2,623   4,915,408
*/
