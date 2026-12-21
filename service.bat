@echo off
if "%1"=="admin" (

    call :load_user_lists

    echo Started with admin rights
) else (
    echo Requesting admin rights...
    powershell -NoProfile -Command "Start-Process 'cmd.exe' -ArgumentList '/c \"\"%~f0\" admin\"' -Verb RunAs"
    exit
)

:check_installation
set "manager=%~dp0"
if not exist "%manager%zapret\latest" call :not_found
set "zapret=%manager%zapret\latest\"

:menu

set "menu_choice=null"

echo Choose an option:
echo 1 - Save Settings
echo 2 - Load Settings
echo 3 - sync lists
echo 4 - open service
echo 5 - update_zapret
echo 0 - leave

set /p "menu_choice=choose an option: "
echo %menu_choice%

if "%menu_choice%"=="1" goto save_settings
if "%menu_choice%"=="2" goto load_settings
if "%menu_choice%"=="3" goto sync_lists
if "%menu_choice%"=="4" goto open_service
if "%menu_choice%"=="5" goto update_zapret
if "%menu_choice%"=="0" exit /b

goto menu

:: create lsts
:load_user_lists
set "LISTS_PATH=%~dp0lists\"

if not exist "%LISTS_PATH%IPs-exclude.txt" (
    echo 203.0.113.113/32>"%LISTS_PATH%IPs-exclude.txt"
)
if not exist "%LISTS_PATH%domains.txt" (
    echo # Never leave this file empty>"%LISTS_PATH%domains.txt"
    echo domain.example.abc>>"%LISTS_PATH%domains.txt"
)
if not exist "%LISTS_PATH%domains-exclude.txt" (
    echo domain.example.abc>"%LISTS_PATH%domains-exclude.txt"
)
exit /b

:check_extracted
set "extracted=1"

if not exist "%~dp0bin\" set "extracted=0"

if "%extracted%"=="0" (
    echo Manager must be extracted from archive first or bin folder not found for some reason
    pause
    exit
)
exit /b 0


:: menu functions
:open_service
cmd /c "%zapret%service.bat"
exit /b

:save_settings

if exist "%~dp0tmp\utils" rd /s /q "%~dp0tmp\utils"
mkdir "%~dp0tmp\utils"

if exist "%zapret%utils\*.enabled" copy /y "%zapret%utils\*.enabled" "%~dp0tmp\utils" >nul

if exist "%zapret%utils\test results" (
    if exist "%manager%tmp\utils\test results" rd /s /q "%manager%tmp\utils\test results"
    mkdir "%manager%tmp\utils\test results"
    copy /y "%zapret%utils\test results" "%manager%tmp\utils\test results" >nul
)

if exist "%zapret%lists\*-user.txt" (
    if exist "%manager%tmp\lists" rd /s /q "%manager%tmp\lists"
    mkdir "%manager%tmp\lists"
    copy /y "%zapret%lists\*-user.txt" "%manager%tmp\lists"
)
echo setting have been saved!
exit /b

:load_settings

if exist "%manager%tmp\utils\*.enabled" (
    del /q /f "%zapret%utils\*.enabled"
    copy /y "%manager%tmp\utils\*.enabled" "%zapret%utils"  >nul
)
if exist "%manager%tmp\utils\test results"  (
    mkdir "%zapret%utils\test results"
    copy /y "%manager%tmp\utils\test results" "%zapret%utils\test results"
)
if exist "%manager%tmp\lists" copy /y "%manager%tmp\lists\*-user.txt" "%zapret%lists"

if exist "%manager%tmp\utils" rd /s /q "%manager%tmp\utils"
if exist "%manager%tmp\lists" rd /s /q "%manager%tmp\lists"

exit /b

:sync_lists
set "zapret_lists=%~dp0zapret\latest\lists"
set "service_lists=%~dp0lists"
if not exist "%zapret_lists%\*-user.txt" goto place_links
echo User lists Already Created
echo 1. Replace
echo 2. Save to manager and Replace will replace your lists
echo 0. Cancel
set /p "menu_choice=Choose an option: "
if "%menu_choice%"=="1" (
    del /q /f "%zapret_lists%\*-user.txt">nul
    goto place_links
)
if "%menu_choice%"=="2" (
    copy /y "%zapret_lists%\list-general-user.txt" "%service_lists%\domains.txt" >nul
    copy /y "%zapret_lists%\list-exclude-user.txt" "%service_lists%\domains-exclude.txt" >nul
    copy /y "%zapret_lists%\ipset-exclude-user.txt" "%service_lists%\IPs-exclude.txt" >nul
    del /q /f "%zapret_lists%\*-user.txt">nul
    goto place_links
)
if "%menu_choice%"=="0" exit /b
goto sync_lists

:place_links
mklink /h "%zapret_lists%\list-general-user.txt" "%service_lists%\domains.txt" >nul
mklink /h "%zapret_lists%\list-exclude-user.txt" "%service_lists%\domains-exclude.txt" >nul
mklink /h "%zapret_lists%\ipset-exclude-user.txt" "%service_lists%\IPs-exclude.txt" >nul
exit /b

:: Zapret Install/Update
:: ==========================================================================================
:update_zapret
call :save_settings
call :download_zapret
call :load_settings
exit /b

:not_found
set "menu_choice=y"
set /p "menu_choice=Zapret instalation wasn't found instal now? [Y/n]: "
if /i "%menu_choice%"=="y" goto download_zapret
echo canceled
pause
exit /b

:: Download Zapret
:: ==========================================================================================
:get_ver
set "GITHUB_VERSION_URL=https://raw.githubusercontent.com/Flowseal/zapret-discord-youtube/main/.service/version.txt"
set "GITHUB_RELEASE_URL=https://github.com/Flowseal/zapret-discord-youtube/releases/tag/"
set "GITHUB_DOWNLOAD_URL=https://github.com/Flowseal/zapret-discord-youtube/releases/latest"
for /f "delims=" %%A in ('powershell -NoProfile -Command "(Invoke-WebRequest -Uri \"%GITHUB_VERSION_URL%\" -Headers @{\"Cache-Control\"=\"no-cache\"} -UseBasicParsing -TimeoutSec 5).Content.Trim()" 2^>nul') do set "GITHUB_VERSION=%%A"
if not defined GITHUB_VERSION (
    echo Warning: failed to fetch the latest version.
    timeout /T 9
    goto menu
)
echo Lastest version: %GITHUB_VERSION%
exit /b

:download_zapret
echo Downloading Zapret...

call :get_ver
if not exist "%manager%tmp\downloads" mkdir "%manager%tmp\downloads"
curl -sS -L -o "%manager%tmp\downloads\latest.zip" "https://github.com/Flowseal/zapret-discord-youtube/releases/download/%GITHUB_VERSION%/zapret-discord-youtube-%GITHUB_VERSION%.zip">nul
echo Downloaded!

if not exist "%manager%tmp\downloads\latest" mkdir "%manager%tmp\downloads\latest"
tar -xf "%manager%tmp\downloads\latest.zip" -C "%manager%tmp\downloads\latest"
echo Extracted
set "zapret_dir="
for /d %%D in ("%manager%tmp\downloads\latest\zapret*") do (
    set "zapret_dir=%%~fD"
    goto zapret_found
)
Echo Zapret folder wasn't found. Try again
pause
exit /b

:zapret_found

if exist "%manager%zapret\latest" rd /s /q "%manager%zapret\latest
move "%zapret_dir%" "%manager%zapret\latest">nul
rd /s /q "%manager%tmp\downloads"
echo Zapret was successfully installed!
exit /b