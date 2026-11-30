@echo off
title QUAN TRA - Auto Launcher
cd /d d:\Sale

:: 1. Khoi dong MariaDB (XAMPP) neu port 3306 chua chay (chay doc lap, khong bi tat theo cua so cha)
netstat -ano | findstr "LISTENING" | findstr ":3306 " >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath 'C:\xampp\mysql\bin\mysqld.exe' -ArgumentList '--defaults-file=C:\xampp\mysql\bin\my.ini' -WindowStyle Hidden"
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
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath 'php' -ArgumentList 'artisan','serve','--host=0.0.0.0','--port=8000' -WorkingDirectory 'd:\Sale\backend' -WindowStyle Hidden"
)

:: 3. Khoi dong Web Frontend (port 5173)
netstat -ano | findstr "LISTENING" | findstr ":5173 " >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath 'cmd.exe' -ArgumentList '/c','npm run dev -- --host' -WorkingDirectory 'd:\Sale\frontend' -WindowStyle Hidden"
)

:: 4. Khoi dong Mobile Web App (port 8088)
netstat -ano | findstr "LISTENING" | findstr ":8088 " >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath 'php' -ArgumentList '-S','0.0.0.0:8088' -WorkingDirectory 'd:\Sale\mobile_app\build\web' -WindowStyle Hidden"
)

exit /b 0
