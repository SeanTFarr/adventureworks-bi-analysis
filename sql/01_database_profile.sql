/* =====================================================================
   01_database_profile.sql
   ---------------------------------------------------------------------
   Purpose : First look at an unfamiliar database. How big is each table,
             what date ranges does it cover, and which version is it?
   Tables  : sys.tables, sys.schemas, sys.partitions (SQL Server catalog)
             Purchasing.PurchaseOrderHeader, Production.WorkOrder,
             Production.TransactionHistory, Production.TransactionHistoryArchive,
             HumanResources.Employee, dbo.AWBuildVersion
   Database: AdventureWorks2025 (OLTP sample)
   Date    : 2026-12-08
   ===================================================================== */

USE AdventureWorks2025;
GO


/* ---------------------------------------------------------------------
   Query 1: Row count for every table
   ---------------------------------------------------------------------
   Reads row counts from SQL Server's own metadata instead of running
   COUNT(*) on all 71 tables. Much faster, and one query covers everything.
   Note: sys.partitions.rows is very close to exact but not guaranteed.
   Use COUNT(*) when you need an exact number.
   --------------------------------------------------------------------- */
SELECT s.name      AS SchemaName,
       t.name      AS TableName,
       SUM(p.rows) AS RowCnt              -- add up rows across partitions (big tables can be split)
FROM sys.tables t                         -- one row per user table
JOIN sys.schemas s                        -- sys.tables only stores schema_id; this gets the schema's name
  ON s.schema_id = t.schema_id
JOIN sys.partitions p                     -- storage info, including a row count
  ON p.object_id = t.object_id
 AND p.index_id IN (0, 1)                 -- IMPORTANT: 0 = heap, 1 = clustered index = the table's own data.
                                          -- Every other index has its own partition rows with the SAME count,
                                          -- so without this filter, tables with extra indexes get counted 2x, 3x...
GROUP BY s.name, t.name                   -- one result row per table
ORDER BY s.name, RowCnt DESC;             -- biggest tables first within each schema

/* Expected (2026-12-08): 71 tables across dbo, HumanResources, Person,
   Production, Purchasing, Sales. Largest:
     Sales.SalesOrderDetail          121,317
     Production.TransactionHistory   113,443
     Production.TransactionHistoryArchive 89,253
     Production.WorkOrder             72,591
     Sales.SalesOrderHeader           31,465
*/


/* ---------------------------------------------------------------------
   Query 9: Date ranges across several tables (UNION ALL)
   ---------------------------------------------------------------------
   UNION ALL stacks the results of several SELECTs on top of each other,
   like pasting ranges one below another in Excel.
   Rules: every SELECT needs the same number of columns with compatible
   types. Column names come from the FIRST SELECT only.
   UNION ALL vs UNION: plain UNION also removes duplicate rows, which costs
   an extra sort. Every row here is different, so UNION ALL is faster and correct.
   --------------------------------------------------------------------- */
SELECT 'PurchaseOrders' AS Src,                       -- text label shows which table the row came from
       MIN(OrderDate)   AS MinD,
       MAX(OrderDate)   AS MaxD
FROM Purchasing.PurchaseOrderHeader
UNION ALL
SELECT 'WorkOrders', MIN(StartDate), MAX(StartDate)
FROM Production.WorkOrder
UNION ALL
SELECT 'TransactionHistory', MIN(TransactionDate), MAX(TransactionDate)
FROM Production.TransactionHistory                    -- recent inventory movements
UNION ALL
SELECT 'TransArchive', MIN(TransactionDate), MAX(TransactionDate)
FROM Production.TransactionHistoryArchive             -- older inventory movements (UNION with the table above for full history)
UNION ALL
SELECT 'EmployeeHire', MIN(HireDate), MAX(HireDate)
FROM HumanResources.Employee;

/* Expected (2026-12-08):
     PurchaseOrders      2022-04-15 to 2025-09-21
     WorkOrders          2022-06-02 to 2025-06-01
     TransactionHistory  2024-07-30 to 2025-08-02
     TransArchive        2022-04-15 to 2024-07-29
     EmployeeHire        2006-06-30 to 2013-05-30   <-- DATA QUIRK: not shifted forward
                                                        like the sales dates (2022-2025).
                                                        Don't mix HR dates with sales dates.
*/


/* ---------------------------------------------------------------------
   Query 10: Version info
   ---------------------------------------------------------------------
   A one-row table Microsoft includes to identify the release.
   SELECT * is fine for a quick look. In real reports, name the columns
   so the query doesn't change if someone adds a column.
   --------------------------------------------------------------------- */
SELECT *
FROM dbo.AWBuildVersion;

/* Expected (2026-12-08): Database Version 17.0.1000.3, VersionDate 2025-10-06 */
