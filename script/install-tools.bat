@echo off
setlocal EnableExtensions DisableDelayedExpansion

rem Prevent an inherited variable from masking CMD's dynamic ERRORLEVEL.
set "ERRORLEVEL="

set "manifest=%~dp0tools.txt"
set "has_entries=0"
set "has_missing=0"
set "has_installable_missing=0"

if not exist "%manifest%" (
    1>&2 echo [ERROR] Tool manifest not found.
    exit /b 1
)

for /f "usebackq eol=# tokens=1-5,*" %%A in ("%manifest%") do (
    if "%%E"=="" (
        1>&2 echo [ERROR] Missing manifest fields.
        exit /b 1
    )

    if not "%%F"=="" (
        1>&2 echo [ERROR] Unexpected manifest fields.
        exit /b 1
    )

    set "has_entries=1"

    call :check_tool "%%A" "%%B"

    if errorlevel 1 (
        set "has_missing=1"

        if "%%D"=="-" (
            echo [INFO] %%A requires manual installation.
        ) else (
            set "has_installable_missing=1"
        )
    )
)

if "%has_entries%"=="0" (
    1>&2 echo [ERROR] Tool manifest contains no requirements.
    exit /b 1
)

if "%has_installable_missing%"=="0" goto :summary

call :check_winget
if errorlevel 1 goto :summary

set "has_missing=0"

for /f "usebackq eol=# tokens=1-5" %%A in ("%manifest%") do (
    call :ensure_tool "%%A" "%%B" "%%D"

    if errorlevel 1 set "has_missing=1"
)

:summary
echo.

if "%has_missing%"=="0" (
    echo [INFO] All required executables are available in PATH.
) else (
    1>&2 echo [WARN] One or more tool requirements remain unresolved.
)

exit /b %has_missing%

:check_tool
setlocal

set "requirement=%~1"
set "executables=%~2"

for %%X in (%executables:,= %) do (
    for %%Y in (%%X.exe) do (
        if not "%%~$PATH:Y"=="" (
            echo [INFO] %requirement%: %%~$PATH:Y
            exit /b 0
        )
    )
)

echo [INFO] Missing %requirement%
exit /b 1

:check_winget
for %%X in (winget.exe) do set "winget_path=%%~$PATH:X"

if not defined winget_path (
    1>&2 echo [WARN] WinGet not found in PATH.
    exit /b 1
)

"%winget_path%" --version >nul 2>&1 || (
    1>&2 echo [WARN] WinGet could not be executed.
    exit /b 1
)

echo [INFO] WinGet is available.
exit /b 0

:ensure_tool
setlocal

set "requirement=%~1"
set "executables=%~2"
set "package_id=%~3"

call :check_tool "%requirement%" "%executables%" >nul
if not errorlevel 1 exit /b 0

if "%package_id%"=="-" exit /b 1

"%winget_path%" list --id "%package_id%" --exact --source winget

set "winget_result=%ERRORLEVEL%"

if "%winget_result%"=="0" (
    1>&2 echo [WARN] %package_id% is already installed. Check PATH.
    exit /b 1
)

rem 0x8A150014 (-1978335212): APPINSTALLER_CLI_ERROR_NO_APPLICATIONS_FOUND
rem Only proceed with installation when no matching installed package is found.
if not "%winget_result%"=="-1978335212" (
    1>&2 echo [ERROR] Failed to check %package_id%. Exit code: %winget_result%
    exit /b 1
)

echo [INFO] Install %package_id%...

"%winget_path%" install --id "%package_id%" --exact --source winget --no-upgrade
set "winget_result=%ERRORLEVEL%"

if not "%winget_result%"=="0" (
    1>&2 echo [ERROR] Failed to install %package_id%. Exit code: %winget_result%
    exit /b 1
)

call :check_tool "%requirement%" "%executables%"
if errorlevel 1 (
    1>&2 echo [WARN] Executable unavailable. Restart the terminal and check PATH.
    exit /b 1
)

exit /b 0
