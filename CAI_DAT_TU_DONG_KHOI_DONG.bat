@echo off
chcp 65001 >nul
echo ========================================================
echo   CAI DAT TU DONG KHOI DONG AURA POS CUNG WINDOWS
echo ========================================================
echo.

:: 1. Copy script khoi dong ngam vao thu muc Startup cua Windows
set "STARTUP_DIR=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup"
copy /Y "d:\Sale\start_aura_pos_silent.vbs" "%STARTUP_DIR%\AuraPOS_AutoStart.vbs" >nul
echo [OK] Da cai dat tu dong khoi dong he thong khi mo may tinh.

:: 2. Dang ky MariaDB lam Windows Service (tu dong bat & tat an toan khi tat may)
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [INFO] Dang yeu cau quyen Administrator de cai dat MariaDB Service...
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

sc query AuraPOS_MariaDB >nul 2>&1
if errorlevel 1 (
    "C:\xampp\mysql\bin\mysqld.exe" --install AuraPOS_MariaDB --defaults-file="C:\xampp\mysql\bin\my.ini"
    sc config AuraPOS_MariaDB start= auto
    echo [OK] Da cai dat Windows Service AuraPOS_MariaDB (tu dong bat & tat an toan).
) else (
    sc config AuraPOS_MariaDB start= auto >nul
    echo [OK] Service AuraPOS_MariaDB da duoc cau hinh tu dong chay.
)

:: Khoi dong ngay neu chua chay
net start AuraPOS_MariaDB >nul 2>&1
call "d:\Sale\start_aura_pos.bat"

echo.
echo [HOAN TAT] Tu nay khach hang chi can mo may va truy cap:
echo   - Web POS / Admin: http://localhost:5173
echo   - Mobile Web App : http://localhost:8088
echo Khong can mo XAMPP Control Panel nua!
echo.
pause
