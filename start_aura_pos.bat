@echo off
title QUAN TRA - Service Launcher
cd /d d:\Sale

:: Tu dong tim duong dan PHP va NPM (tranh loi khi chay duoi quyen SYSTEM)
set "PHP_EXE=php"
if exist "D:\php-8.5.1-nts-Win32-vs17-x64\php.exe" set "PHP_EXE=D:\php-8.5.1-nts-Win32-vs17-x64\php.exe"
if "%PHP_EXE%"=="php" if exist "C:\xampp\php\php.exe" set "PHP_EXE=C:\xampp\php\php.exe"

set "NPM_CMD=npm.cmd"
if exist "C:\Program Files\nodejs\npm.cmd" set "NPM_CMD=C:\Program Files\nodejs\npm.cmd"

:: 1. Khoi dong MariaDB (XAMPP) neu port 3306 chua chay (dung /C: de khong nham :33060)
netstat -ano | findstr /C:"LISTENING" | findstr /C:":3306 " >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath 'C:\xampp\mysql\bin\mysqld.exe' -ArgumentList '--defaults-file=C:\xampp\mysql\bin\my.ini' -WorkingDirectory 'C:\xampp\mysql\bin' -WindowStyle Hidden"
    for /L %%i in (1,1,20) do (
        netstat -ano | findstr /C:"LISTENING" | findstr /C:":3306 " >nul 2>&1
        if not errorlevel 1 goto :mysql_ready
        timeout /t 1 /nobreak >nul
    )
)
:mysql_ready

:: 2. Khoi dong Laravel Backend (port 8000)
netstat -ano | findstr /C:"LISTENING" | findstr /C:":8000 " >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath '%PHP_EXE%' -ArgumentList 'artisan','serve','--host=0.0.0.0','--port=8000' -WorkingDirectory 'd:\Sale\backend' -WindowStyle Hidden"
)

:: 3. Khoi dong Web Frontend (port 5173)
netstat -ano | findstr /C:"LISTENING" | findstr /C:":5173 " >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath '%NPM_CMD%' -ArgumentList 'run','dev','--','--host' -WorkingDirectory 'd:\Sale\frontend' -WindowStyle Hidden"
)

:: 4. Khoi dong Mobile Web App (port 8088)
netstat -ano | findstr /C:"LISTENING" | findstr /C:":8088 " >nul 2>&1
if errorlevel 1 (
    if exist "d:\Sale\mobile_app\build\web" (
        powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath '%PHP_EXE%' -ArgumentList '-S','0.0.0.0:8088' -WorkingDirectory 'd:\Sale\mobile_app\build\web' -WindowStyle Hidden"
    )
)

exit /b 0
