@echo off
chcp 65001 >nul

REM Window first. --classic / --gui / --menu, or any failure, keeps the console below.
if /i "%~1"=="--classic" goto :CONSOLE
if /i "%~1"=="--gui" goto :CONSOLE
if /i "%~1"=="--menu" goto :CONSOLE
if not exist "%~dp0lib\dashboard\launch.ps1" goto :CONSOLE
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0lib\dashboard\launch.ps1" -Screen home
if not errorlevel 1 exit /b 0
:CONSOLE
title Railway CLI Kit - Start Here (Korean)
cd /d "%~dp0"

REM ============================================
REM   Korean guide launcher. All Korean text lives
REM   in lib\start.ps1 (UTF-8 BOM) so cmd never
REM   mangles it. This .bat stays ASCII on purpose.
REM ============================================

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0lib\start.ps1"
if %errorlevel% NEQ 0 (
    echo.
    echo [!] Could not open the Korean guide.
    echo     You can still use INSTALL.bat / RUN.bat / UNINSTALL.bat directly.
    echo.
    pause
)
exit /b 0
