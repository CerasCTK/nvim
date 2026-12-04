@echo off
setlocal EnableExtensions DisableDelayedExpansion

set "manifest=%~dp0tools.txt"
set "has_entries=0"
set "has_missing=0"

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

    if errorlevel 1 set "has_missing=1"
)

if "%has_entries%"=="0" (
    1>&2 echo [ERROR] Tool manifest contains no requirements.
    exit /b 1
)

exit /b %has_missing%

:check_tool
setlocal

set "requirement=%~1"
set "executables=%~2"

for %%X in (%executables:,= %) do (
    for %%Y in (%%X.exe) do (
        if not "%%~$PATH:Y"=="" (
            echo [OK] %requirement%: %%~$PATH:Y
            exit /b 0
        )
    )
)

echo [MISSING] %requirement%
exit /b 1
