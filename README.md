# Garmin ELT Pipeline

A metadata-driven ELT pipeline for extracting, loading, and transforming Garmin Connect data into a dimensional model on SQL Server.

## Data Flow & Architecture

The project follows a Metadata-Driven ELT approach, separating Extraction/Load, Transformation, and Serving responsibilities:

1. **Extraction (GarminDB CLI)**: Triggers the external `GarminDB` tool to synchronize the latest health and activity data from Garmin Connect into local SQLite databases.
2. **Load (Python)**: `extract/garmin_dailyprocess.py` reads active table metadata from `[acc].[SrcTableConfig]`, extracts incremental or full batches from SQLite, and loads them into the `stg` (Staging) schema in SQL Server using `fast_executemany`.
3. **Transform (T-SQL)**: Transformation logic is pushed down to SQL Server via `[dbo].[p_MasterDataLoad]`, which executes set-based `MERGE` statements into the `src` (Target) schema.
4. **Aggregation & Serving Views (T-SQL)**: Downstream summary tables (`dbo` schema), sport classification metadata (`[acc].[SportCategoryMap]`)

## Project Structure

```text
├── database/         # SDK-style SQL Database Project (.sqlproj, per-schema DDL, PostDeployment.sql, publish profile)
├── extract/          # Python extraction module (loads data from SQLite to SQL Server)
├── logs/             # Pipeline execution logs (ignored by Git)
├── orchestration/    # Batch scripts (.bat) for database deployment and the 3-step ELT + Export process
├── scripts/          # Ad-hoc diagnostic and utility scripts (e.g., getsqliteschema.py)
├── .env.example      # Template for environment variables (DB connections, paths, Drive config)
├── .gitignore        # Excludes secrets (.env, logs, build artifacts (bin/obj/*.dacpac)
├── requirements.txt  # Python virtual environment dependencies
└── README.md         # Project documentation
```

## Prerequisites

* Python 3.10+
* SQL Server (Developer/Express) with ODBC Driver 17+
* [.NET 8+ SDK](https://dotnet.microsoft.com/download) and `SqlPackage` CLI (`dotnet tool install -g microsoft.sqlpackage`) for building and deploying the SQL Database Project
* [GarminDB](https://github.com/tcgoetz/GarminDB) configured and synced locally

## Setup Instructions

### 1. Core ELT & Database Setup

1. Clone this repository.
2. Create a virtual environment (`.venv`) and install Python dependencies:
   ```cmd
   .\.venv\Scripts\python.exe -m pip install -r requirements.txt
   ```
3. Copy `.env.example` to `.env` and configure your SQL Server connection details and local GarminDB paths.
4. *(Optional, recommended when updating an existing database)* Run the deployment wrapper without flags to build the `.sqlproj` and generate a dry-run preview script (`database/bin/Release/deploy_preview.sql`):
   ```cmd
   .\orchestration\deploy_db.bat
   ```
5. Build and publish the database schema (and run `PostDeployment.sql` to seed `[acc].[SrcTableConfig]`, `[acc].[SportCategoryMap]`, `[acc].[AnalyticsWeights]`, and `[dim].[CalendarDate]`):
   ```cmd
   .\orchestration\deploy_db.bat --publish
   ```
   *(Note: Ephemeral staging tables in `[stg]` are managed dynamically by `extract/garmin_dailyprocess.py` and are intentionally excluded from the `.sqlproj` model; `DropObjectsNotInSource=False` in the publish profile preserves them during deployments.)*

## Execution

* **Full daily pipeline (GarminDB → SQL Server):**
  ```cmd
  orchestration\master_garmin_daily.bat
  ```
  
* **Local ELT:**
  ```cmd
  orchestration\master_garmin_daily.bat 
  ```