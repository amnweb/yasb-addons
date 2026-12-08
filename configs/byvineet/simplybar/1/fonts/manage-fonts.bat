@echo off
rem Installs or uninstalls optional SimplyBar fonts (Google Sans & Material Symbols Rounded)
rem for the current user. Tracks SimplyBar-installed fonts so pre-existing user fonts are
rem never overwritten or removed on uninstall.
setlocal EnableDelayedExpansion

set "FONTS_DIR=%LOCALAPPDATA%\Microsoft\Windows\Fonts"
set "REG=HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts"
set "REG_ALL=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts"
rem SimplyBar's addon data folder (see YASB addon docs)
set "STATE_DIR=%LOCALAPPDATA%\YASB\data\byvineet.simplybar"
set "LEGACY_MANIFEST=%LOCALAPPDATA%\YASB\simplybar-fonts.txt"
set "MANIFEST=%STATE_DIR%\simplybar-fonts.txt"

if /i "%~1"=="install" goto :install
if /i "%~1"=="uninstall" goto :uninstall

echo SimplyBar Optional Font Manager
echo   1. Install fonts (Google Sans + Material Symbols Rounded)
echo   2. Uninstall fonts installed by SimplyBar
echo.
choice /c 12 /n /m "Select an option [1/2]: "
if errorlevel 2 goto :uninstall
if errorlevel 1 goto :install
goto :eof

:install
if not exist "%FONTS_DIR%" mkdir "%FONTS_DIR%"
if not exist "%STATE_DIR%" mkdir "%STATE_DIR%"
rem Carry over the install manifest from SimplyBar 1.0.x so its fonts stay tracked
if not exist "%MANIFEST%" (
    if exist "%LEGACY_MANIFEST%" copy /y "%LEGACY_MANIFEST%" "%MANIFEST%" >nul
)

set "TMP_DIR=%TEMP%\simplybar-fonts-%RANDOM%-%RANDOM%"
mkdir "%TMP_DIR%" 2>nul

call :install_one "GoogleSans.ttf" "Google Sans (TrueType)" "https://github.com/google/fonts/raw/main/ofl/googlesans/GoogleSans%%5BGRAD%%2Copsz%%2Cwght%%5D.ttf"
call :install_one "MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf" "Material Symbols Rounded (TrueType)" "https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsRounded%%5BFILL%%2CGRAD%%2Copsz%%2Cwght%%5D.ttf"

if exist "%TMP_DIR%" rmdir /s /q "%TMP_DIR%" 2>nul

echo.
echo Done. If YASB is running, restart it so it picks up any newly installed fonts.
if "%~1"=="" pause
goto :eof

:install_one
set "F_FILE=%~1"
set "F_REG=%~2"
set "F_URL=%~3"

reg query "%REG%" /v "%F_REG%" >nul 2>&1
if not errorlevel 1 (
    echo %F_REG% is already installed ^(skipping^).
    goto :eof
)
reg query "%REG_ALL%" /v "%F_REG%" >nul 2>&1
if not errorlevel 1 (
    echo %F_REG% is already installed system-wide ^(skipping^).
    goto :eof
)
if exist "%FONTS_DIR%\%F_FILE%" (
    echo %F_FILE% already exists in user Fonts folder ^(skipping^).
    goto :eof
)

set "SRC_FILE=%~dp0%F_FILE%"
if exist "%SRC_FILE%" (
    copy /y "%SRC_FILE%" "%TMP_DIR%\%F_FILE%" >nul
) else (
    echo Downloading %F_REG%...
    powershell -NoProfile -Command "try { Invoke-WebRequest -Uri '%F_URL%' -OutFile '%TMP_DIR%\%F_FILE%' -UseBasicParsing -ErrorAction Stop } catch { exit 1 }"
    if errorlevel 1 (
        echo Failed to download %F_REG%.
        goto :eof
    )
)

for %%A in ("%TMP_DIR%\%F_FILE%") do set "F_SIZE=%%~zA"
if not defined F_SIZE set "F_SIZE=0"
if %F_SIZE% LSS 10000 (
    echo Downloaded file for %F_REG% is invalid or empty.
    goto :eof
)

copy /y "%TMP_DIR%\%F_FILE%" "%FONTS_DIR%\%F_FILE%" >nul
if errorlevel 1 (
    echo Failed to copy %F_FILE% to %FONTS_DIR%.
    goto :eof
)
reg add "%REG%" /v "%F_REG%" /t REG_SZ /d "%FONTS_DIR%\%F_FILE%" /f >nul
if errorlevel 1 (
    del /q "%FONTS_DIR%\%F_FILE%" >nul 2>&1
    echo Failed to register %F_REG%.
    goto :eof
)

findstr /x /c:"%F_FILE%|%F_REG%" "%MANIFEST%" >nul 2>&1
if errorlevel 1 (
    >>"%MANIFEST%" echo %F_FILE%^|%F_REG%
)
echo Installed %F_REG%
goto :eof

:uninstall
if not exist "%MANIFEST%" (
    echo No SimplyBar-managed fonts found to uninstall.
    echo Pre-existing user fonts are left untouched.
    if "%~1"=="" pause
    goto :eof
)

for /f "usebackq tokens=1,2 delims=|" %%A in ("%MANIFEST%") do (
    reg delete "%REG%" /v "%%B" /f >nul 2>&1
    del /q "%FONTS_DIR%\%%A" >nul 2>&1
    echo Removed %%B
)
del /q "%MANIFEST%" >nul 2>&1

echo.
echo SimplyBar-managed fonts removed. Restart YASB if it is running.
if "%~1"=="" pause
goto :eof
