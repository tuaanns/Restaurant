@echo off
chcp 65001 >nul
title QUAN TRA - Dang khoi dong...
cd /d d:\Sale

echo Dang kiem tra va khoi dong he thong QUAN TRA...
echo.

:: 1. MariaDB
netstat -ano | findstr "LISTENING" | findstr ":3306 " >nul 2>&1
if errorlevel 1 (
    echo [1/4] Bat MariaDB...
    :: Thu chay qua Task Scheduler truoc (khong can Admin)
    schtasks /run /tn "AuraPOS_MariaDB" >nul 2>&1
    if errorlevel 1 (
        :: Neu chua co Task thi chay truc tiep
        start "" /B "C:\xampp\mysql\bin\mysqld.exe" --defaults-file="C:\xampp\mysql\bin\my.ini"
    )
    :: Cho MariaDB san sang (toi da 15 giay)
    for /L %%i in (1,1,15) do (
        netstat -ano | findstr "LISTENING" | findstr ":3306 " >nul 2>&1
        if not errorlevel 1 goto :mysql_ok
        timeout /t 1 /nobreak >nul
    )
    echo [!] MariaDB mat nhieu thoi gian khoi dong, tiep tuc...
) else (
    echo [1/4] MariaDB: Dang chay
)
:mysql_ok

:: 2. Laravel Backend
netstat -ano | findstr "LISTENING" | findstr ":8000 " >nul 2>&1
if errorlevel 1 (
    echo [2/4] Bat Laravel Backend...
    schtasks /run /tn "AuraPOS_Laravel" >nul 2>&1
    if errorlevel 1 (
        powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath 'php' -ArgumentList 'artisan','serve','--host=0.0.0.0','--port=8000' -WorkingDirectory 'd:\Sale\backend' -WindowStyle Hidden"
    )
    timeout /t 4 /nobreak >nul
) else (
    echo [2/4] Laravel Backend: Dang chay
)

:: 3. Frontend Vite
netstat -ano | findstr "LISTENING" | findstr ":5173 " >nul 2>&1
if errorlevel 1 (
    echo [3/4] Bat Web Frontend...
    schtasks /run /tn "AuraPOS_Frontend" >nul 2>&1
    if errorlevel 1 (
        powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath 'cmd.exe' -ArgumentList '/c','npm run dev -- --host' -WorkingDirectory 'd:\Sale\frontend' -WindowStyle Hidden"
    )
    timeout /t 6 /nobreak >nul
) else (
    echo [3/4] Web Frontend: Dang chay
)

:: 4. Mobile Web App
netstat -ano | findstr "LISTENING" | findstr ":8088 " >nul 2>&1
if errorlevel 1 (
    echo [4/4] Bat Mobile App...
    schtasks /run /tn "AuraPOS_Mobile" >nul 2>&1
    if errorlevel 1 (
        powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath 'php' -ArgumentList '-S','0.0.0.0:8088' -WorkingDirectory 'd:\Sale\mobile_app\build\web' -WindowStyle Hidden"
    )
) else (
    echo [4/4] Mobile App: Dang chay
)

echo.
echo He thong da san sang! Dang mo trinh duyet...
timeout /t 2 /nobreak >nul
start "" "http://localhost:5173"
exit /b 0
