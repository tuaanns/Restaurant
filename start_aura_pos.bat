@echo off
title AURA POS - Auto Launcher
cd /d d:\Sale

:: 1. Khoi dong MariaDB (XAMPP) neu port 3306 chua chay
netstat -ano | findstr "LISTENING" | findstr ":3306 " >nul 2>&1
if errorlevel 1 (
    start "" /B "C:\xampp\mysql\bin\mysqld.exe" --defaults-file="C:\xampp\mysql\bin\my.ini"
    :: Cho toi da 15 giay de MySQL san sang
    for /L %%i in (1,1,15) do (
        netstat -ano | findstr "LISTENING" | findstr ":3306 " >nul 2>&1
        if not errorlevel 1 goto mysql_ready
        timeout /t 1 /nobreak >nul
    )
)
:mysql_ready

:: 2. Khoi dong Laravel Backend (port 8000)
netstat -ano | findstr "LISTENING" | findstr ":8000 " >nul 2>&1
if errorlevel 1 (
    start "" /B cmd /c "cd /d d:\Sale\backend && php artisan serve --host=0.0.0.0 --port=8000"
)

:: 3. Khoi dong Web Frontend (port 5173)
netstat -ano | findstr "LISTENING" | findstr ":5173 " >nul 2>&1
if errorlevel 1 (
    start "" /B cmd /c "cd /d d:\Sale\frontend && npm run dev -- --host"
)

:: 4. Khoi dong Mobile Web App (port 8088)
netstat -ano | findstr "LISTENING" | findstr ":8088 " >nul 2>&1
if errorlevel 1 (
    start "" /B cmd /c "cd /d d:\Sale\mobile_app\build\web && php -S 0.0.0.0:8088"
)

exit /b 0
