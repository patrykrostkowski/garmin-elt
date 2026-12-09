@echo off
REM Dialect: Windows Batch (cmd.exe) - path assumes orchestration\deploy_db.bat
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
        if /i "%%A"=="DB_SERVER" set "DB_SERVER=%%~B"
        if /i "%%A"=="DB_NAME" set "DB_NAME=%%~B"
    )
)

set "CONN_STR=Server=%DB_SERVER%;Database=%DB_NAME%;Integrated Security=True;TrustServerCertificate=True;"

echo [INFO] Target: %DB_SERVER% / %DB_NAME%
echo [1/2] Building %SQLPROJ% ...
dotnet build "%SQLPROJ%" -c Release
if errorlevel 1 (
    echo [ERROR] dotnet build failed.
    goto :finish_err
)

where sqlpackage >nul 2>&1
if errorlevel 1 (
    echo [ERROR] sqlpackage not found in PATH. Run: dotnet tool install -g microsoft.sqlpackage
    goto :finish_err
)

if /i "%~1"=="--publish" (
    echo [2/2] Publishing to %DB_SERVER%\%DB_NAME% ...
    sqlpackage /Action:Publish /SourceFile:"%DACPAC%" /Profile:"%PROFILE%" /TargetConnectionString:"%CONN_STR%"
) else (
    echo [2/2] Generating dry-run script ^(pass --publish to deploy^)...
    sqlpackage /Action:Script /SourceFile:"%DACPAC%" /Profile:"%PROFILE%" /TargetConnectionString:"%CONN_STR%" /OutputPath:"%PREVIEW_SQL%"
    if not errorlevel 1 echo [OK] Dry-run script saved to: %PREVIEW_SQL%
)
if errorlevel 1 (
    echo [ERROR] sqlpackage failed.
    goto :finish_err
)

call :maybe_pause
exit /b 0

:finish_err
call :maybe_pause
exit /b 1

:maybe_pause
echo %cmdcmdline% | find /i "%~nx0" >nul
if not errorlevel 1 pause
exit /b 0