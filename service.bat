@echo off
if "%1"=="admin" (

    call :load_user_lists

    echo Started with admin rights
) else (
    call :check_extracted
    echo Requesting admin rights...
    powershell -NoProfile -Command "Start-Process 'cmd.exe' -ArgumentList '/c \"\"%~f0\" admin\"' -Verb RunAs"
    exit
)
 
:menu

set "menu_choice=null"

echo Choose an option:
echo 1 - Save Settings
echo 2 - Load Settings
echo 3 - sync lists
echo 0 - leave

set /p "menu_choice=choose an option: "
echo %menu_choice%

if "%menu_choice%"=="1" goto save_settings
if "%menu_choice%"=="2" goto load_settings
if "%menu_choice%"=="3" goto sync_lists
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
:save_settings

if exist "%~dp0tmp\utils" rd /s /q "%~dp0tmp\utils"
mkdir "%~dp0tmp\utils"
copy /y "%~dp0zapret\latest\utils\*.enabled" "%~dp0tmp\utils" >nul

echo setting have been saved!
goto menu

:load_settings

if exist "%~dp0tmp\utils" (
    copy /y "%~dp0tmp\utils\" "%~dp0zapret\latest\utils\" >nul
    rd /s /q "%~dp0tmp\utils"
    echo settings loaded, restart service
) else (
    echo error, no settings found
)
goto menu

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
    goto place_links
)
if "%menu_choice%"=="2" (
    copy /y "%zapret_lists%\list-general-user.txt" "%service_lists%\domains.txt" >nul
    copy /y "%zapret_lists%\list-exclude-user.txt" "%service_lists%\domains-exclude.txt" >nul
    copy /y "%zapret_lists%\ipset-exclude-user.txt" "%service_lists%\IPs-exclude.txt" >nul
    goto place_links
)
if "%menu_choice%"=="0" goto menu
goto sync_lists

:place_links
del /q /f "%zapret_lists%\*-user.txt">nul
mklink /h "%zapret_lists%\list-general-user.txt" "%service_lists%\domains.txt" >nul
mklink /h "%zapret_lists%\list-exclude-user.txt" "%service_lists%\domains-exclude.txt" >nul
mklink /h "%zapret_lists%\ipset-exclude-user.txt" "%service_lists%\IPs-exclude.txt" >nul
goto menu