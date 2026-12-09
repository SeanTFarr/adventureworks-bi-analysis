# AdventureWorks BI Analysis – Project notes for Claude

<!-- My personal preferences (skill levels, how to respond, check-before-changing rules)
     live in the parent folder's CLAUDE.md (C:\Users\kyobu\Projects\CLAUDE.md),
     which Claude Code also loads here. This file is only for THIS project. -->

## Purpose
Practice repo for SQL, Power BI, Excel, and Python analysis using the
Microsoft AdventureWorks sample database. It is also the template for how
we set up future project repos together.

## Environment
- Database: AdventureWorks2025 (OLTP sample) on local SQL Server 2025 (17.0.1000), server `localhost`
- Connecting: the server uses a self-signed certificate. Use "Trust server certificate" in SSMS/VS Code, or `-C` with sqlcmd
- Tools: SSMS / VS Code, Power BI Desktop, Excel, Python

## Folder layout
- sql/        – queries, one topic per file, heavily commented
- powerbi/    – Power BI files (prefer .pbip format for version control)
- python/     – analysis scripts / notebooks
- docs/       – notes, data dictionary, findings

## Conventions
- SQL files: comment every clause; header comment with purpose, tables used, date.
- Verify row counts / totals against the source before building visuals on them.
- Never commit database backups (.bak) or credentials.
