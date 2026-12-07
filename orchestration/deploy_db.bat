@echo off

setlocal EnableExtensions

set "PROJECT_ROOT=%~dp0.."
set "ENV_FILE=%PROJECT_ROOT%\.env"
set "SQLPROJ=%PROJECT_ROOT%\database\mygarmin.sqlproj"
set "DACPAC=%PROJECT_ROOT%\database\bin\Release\mygarmin.dacpac"
set "PROFILE=%PROJECT_ROOT%\database\mygarmin.publish.xml"
set "PREVIEW_SQL=%PROJECT_ROOT%\database\bin\Release\deploy_preview.sql"

set "DB_SERVER=localhost"
set "DB_NAME=mygarmin"

if exist "%ENV_FILE%" (
    for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%ENV_FILE%") do (
        if /i "%%A"=="DB_SERVER" set "DB_SERVER=%%B"
        if /i "%%A"=="DB_NAME" set "DB_NAME=%%B"
    )
)

set "CONN_STR=Server=%DB_SERVER%;Database=%DB_NAME%;Integrated Security=True;TrustServerCertificate=True;"

dotnet build "%SQLPROJ%" -c Release
if errorlevel 1 exit /b 1

if /i "%~1"=="--publish" (
    sqlpackage /Action:Publish /SourceFile:"%DACPAC%" /Profile:"%PROFILE%" /TargetConnectionString:"%CONN_STR%"
) else (
    sqlpackage /Action:Script /SourceFile:"%DACPAC%" /Profile:"%PROFILE%" /TargetConnectionString:"%CONN_STR%" /OutputPath:"%PREVIEW_SQL%"
    if not errorlevel 1 echo Dry-run script saved to: %PREVIEW_SQL%
)
if errorlevel 1 exit /b 1

endlocal