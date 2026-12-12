@echo off
setlocal EnableExtensions EnableDelayedExpansion

title HP Smart Tank 790 - Windows 7 (v3) Installer

set "DRIVER_DIR=%~dp0"
if "%DRIVER_DIR:~-1%"=="\" set "DRIVER_DIR=%DRIVER_DIR:~0,-1%"
set "INF_PATH=%DRIVER_DIR%\hpygid35.inf"
set "DRIVER_NAME=HP Smart Tank 790 series PCL3 (V3)"
set "DEFAULT_PRINTER_NAME=HP Smart Tank 790"

echo ============================================================
echo   HP Smart Tank 790 series PCL3 (V3) - Windows 7 Installer
echo ============================================================
echo.

:: 1. Verify Administrator privileges
net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] This script must be run as Administrator.
    echo Right-click this file and select "Run as administrator".
    echo.
    pause
    exit /b 1
)

:: 2. Verify INF exists
if not exist "%INF_PATH%" (
    echo [ERROR] Driver INF not found: "%INF_PATH%"
    echo Make sure this script stays inside the ST790-Win7-Print-v3 folder.
    echo.
    pause
    exit /b 1
)

:: 3. Stage and install v3 driver package into Windows 7
echo [1/3] Adding driver package to Windows Driver Store...
pnputil -i -a "%INF_PATH%"
if errorlevel 1 (
    echo [WARN] pnputil returned a non-zero exit code. Continuing with PrintUI...
)

echo.
echo [2/3] Registering printer driver "%DRIVER_NAME%"...
rundll32 printui.dll,PrintUIEntry /ia /m "%DRIVER_NAME%" /f "%INF_PATH%"
if errorlevel 1 (
    echo [ERROR] Failed to register the printer driver.
    echo If Windows 7 blocked the SHA-256 signature, install KB4474419 or allow the driver prompt.
    echo.
    pause
    exit /b 1
)

echo.
echo [3/3] Select connection method:
echo   1. Network printer by IP address (Standard TCP/IP Port 9100)
echo   2. Shared printer on another PC (UNC path \\HOST\Share using local v3 driver)
echo   3. Driver only (exit now; add printer manually later)
echo.
set /p "MODE=Choose an option [1-3]: "

if "%MODE%"=="1" goto :INSTALL_IP
if "%MODE%"=="2" goto :INSTALL_SHARE
if "%MODE%"=="3" goto :DRIVER_ONLY

echo [ERROR] Invalid selection.
pause
exit /b 1

:INSTALL_IP
echo.
set /p "PRINTER_IP=Enter printer IP address (e.g. 192.168.1.50): "
if "%PRINTER_IP%"=="" (
    echo [ERROR] IP address cannot be empty.
    pause
    exit /b 1
)

set /p "PRINTER_NAME=Printer display name [%DEFAULT_PRINTER_NAME%]: "
if "%PRINTER_NAME%"=="" set "PRINTER_NAME=%DEFAULT_PRINTER_NAME%"

set "PORT_NAME=IP_%PRINTER_IP%"

:: Locate prnport.vbs regardless of Windows 7 UI language (en-US, es-ES, etc.)
set "PRNPORT_VBS="
for /f "delims=" %%F in ('dir /b /s "%SystemRoot%\System32\Printing_Admin_Scripts\prnport.vbs" 2^>nul') do (
    set "PRNPORT_VBS=%%F"
)

if "%PRNPORT_VBS%"=="" (
    echo [ERROR] Could not locate prnport.vbs in System32\Printing_Admin_Scripts.
    pause
    exit /b 1
)

echo Creating Standard TCP/IP port %PORT_NAME% (%PRINTER_IP%:9100)...
cscript //nologo "%PRNPORT_VBS%" -a -r "%PORT_NAME%" -h "%PRINTER_IP%" -o raw -n 9100
if errorlevel 1 (
    echo [WARN] Port creation returned a warning (port may already exist). Continuing...
)

echo Creating printer "%PRINTER_NAME%"...
rundll32 printui.dll,PrintUIEntry /if /b "%PRINTER_NAME%" /f "%INF_PATH%" /r "%PORT_NAME%" /m "%DRIVER_NAME%"
if errorlevel 1 (
    echo [ERROR] Failed to create the printer queue.
    pause
    exit /b 1
)
goto :POST_INSTALL

:INSTALL_SHARE
echo.
echo NOTE: Using a Local Port bound to the UNC share avoids Win10/11 v4 Point-and-Print errors on Win7.
set /p "UNC_PATH=Enter shared printer UNC path (e.g. \\192.168.1.10\HP790): "
if "%UNC_PATH%"=="" (
    echo [ERROR] UNC path cannot be empty.
    pause
    exit /b 1
)

set /p "PRINTER_NAME=Printer display name [%DEFAULT_PRINTER_NAME%]: "
if "%PRINTER_NAME%"=="" set "PRINTER_NAME=%DEFAULT_PRINTER_NAME%"

echo Registering Local Port "%UNC_PATH%"...
reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Ports" /v "%UNC_PATH%" /t REG_SZ /d "" /f >nul
if errorlevel 1 (
    echo [ERROR] Failed to register Local Port in registry.
    pause
    exit /b 1
)

echo Restarting Print Spooler to load the new port...
net stop spooler >nul 2>&1
net start spooler >nul 2>&1

echo Creating printer "%PRINTER_NAME%"...
rundll32 printui.dll,PrintUIEntry /if /b "%PRINTER_NAME%" /f "%INF_PATH%" /r "%UNC_PATH%" /m "%DRIVER_NAME%"
if errorlevel 1 (
    echo [ERROR] Failed to create the printer queue.
    echo Verify network connectivity and credentials to "%UNC_PATH%".
    pause
    exit /b 1
)
goto :POST_INSTALL

:POST_INSTALL
echo.
set /p "SET_DEFAULT=Set "%PRINTER_NAME%" as default printer? [Y/N]: "
if /i "%SET_DEFAULT%"=="Y" (
    rundll32 printui.dll,PrintUIEntry /y /n "%PRINTER_NAME%"
)

set /p "TEST_PAGE=Print a test page now? [Y/N]: "
if /i "%TEST_PAGE%"=="Y" (
    rundll32 printui.dll,PrintUIEntry /k /n "%PRINTER_NAME%"
)

echo.
echo [OK] Installation finished successfully.
pause
exit /b 0

:DRIVER_ONLY
echo.
echo [OK] Driver "%DRIVER_NAME%" is installed and ready in Windows 7.
pause
exit /b 0
