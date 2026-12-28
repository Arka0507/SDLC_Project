# Retail & E-Commerce Data Cleaning & ETL Pipeline (SQL Server / SSMS)

## Project Overview
An end-to-end Data Engineering and Data Cleaning project built using **Microsoft SQL Server (SSMS)**. The goal is to ingest raw, messy retail and e-commerce CSV datasets into a staging schema (`stg`), apply step-by-step T-SQL data cleaning and transformation rules, and load validated, analysis-ready tables into a production schema (`prod`) for downstream reporting and Power BI dashboards.

---

## Tech Stack
- **Database & ETL:** Microsoft SQL Server, SQL Server Management Studio (SSMS), T-SQL
- **Spreadsheet & Profiling:** Microsoft Excel, Power Query
- **Version Control:** GitHub
- **Target BI Layer:** Power BI

---

## Repository Structure
```text
├── 01_raw_data/          # Original raw CSV datasets
├── 02_cleaned_data/      # Exported clean CSVs (if applicable)
├── 03_sql_scripts/       # Step-by-step SSMS cleaning & transformation scripts
├── 04_excel_files/       # Excel profiling & Power Query workbooks
└── README.md             # Project documentation
