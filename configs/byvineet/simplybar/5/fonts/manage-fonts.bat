@echo off
setlocal

set "SCRIPT=%~dp0install-fonts.ps1"
if not exist "%SCRIPT%" (
    echo [ERROR] Could not find install-fonts.ps1 next to this file.
    if "%~1"=="" pause
    exit /b 1
)

if /i "%~1"=="install" goto install
if /i "%~1"=="uninstall" goto uninstall

echo.
echo SimplyBar Font Manager
echo ----------------------
echo 1. Install Google Sans and Material Symbols Rounded
echo 2. Uninstall fonts installed by SimplyBar
echo.
choice /c 12 /n /m "Select an option [1/2]: "
if errorlevel 2 goto uninstall
if errorlevel 1 goto install
exit /b 0

:install
echo.
echo Installing fonts for the current Windows user...
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%SCRIPT%" -Action Install
set "RESULT=%ERRORLEVEL%"
if "%~1"=="" pause
exit /b %RESULT%

:uninstall
echo.
echo Removing fonts installed by SimplyBar...
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%SCRIPT%" -Action Uninstall
set "RESULT=%ERRORLEVEL%"
if "%~1"=="" pause
exit /b %RESULT%
