@echo off
chcp 65001 >nul
echo ========================================================
echo   CAI DAT TU DONG KHOI DONG QUAN TRA POS
echo   (Su dung Task Scheduler - khong can cai them)
echo ========================================================
echo.

:: Kiem tra quyen Admin
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [!] Can quyen Administrator. Dang yeu cau quyen...
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo [1/4] Dang tao Task tu dong khoi dong MariaDB...
schtasks /delete /tn "AuraPOS_MariaDB" /f >nul 2>&1
schtasks /create /tn "AuraPOS_MariaDB" /tr "\"C:\xampp\mysql\bin\mysqld.exe\" --defaults-file=\"C:\xampp\mysql\bin\my.ini\"" /sc onstart /ru SYSTEM /rl HIGHEST /f >nul 2>&1
if errorlevel 1 (
    echo [WARN] Task MariaDB - thu phuong an khac...
    powershell -NoProfile -Command "& { $action = New-ScheduledTaskAction -Execute 'C:\xampp\mysql\bin\mysqld.exe' -Argument '--defaults-file=\"C:\xampp\mysql\bin\my.ini\"' -WorkingDirectory 'C:\xampp\mysql\bin'; $trigger = New-ScheduledTaskTrigger -AtStartup; $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest; Register-ScheduledTask -TaskName 'AuraPOS_MariaDB' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null; Write-Host '[OK] Task AuraPOS_MariaDB da duoc tao.' }"
) else (
    echo [OK] Task AuraPOS_MariaDB da duoc tao.
)

echo [2/4] Dang tao Task tu dong khoi dong Laravel Backend...
schtasks /delete /tn "AuraPOS_Laravel" /f >nul 2>&1
powershell -NoProfile -Command "& { $action = New-ScheduledTaskAction -Execute 'php' -Argument 'artisan serve --host=0.0.0.0 --port=8000' -WorkingDirectory 'd:\Sale\backend'; $trigger = New-ScheduledTaskTrigger -AtStartup; $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest; Register-ScheduledTask -TaskName 'AuraPOS_Laravel' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null; Write-Host '[OK] Task AuraPOS_Laravel da duoc tao.' }"

echo [3/4] Dang tao Task tu dong khoi dong Frontend (Vite)...
schtasks /delete /tn "AuraPOS_Frontend" /f >nul 2>&1
powershell -NoProfile -Command "& { $action = New-ScheduledTaskAction -Execute 'cmd.exe' -Argument '/c npm run dev -- --host' -WorkingDirectory 'd:\Sale\frontend'; $trigger = New-ScheduledTaskTrigger -AtStartup; $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest; Register-ScheduledTask -TaskName 'AuraPOS_Frontend' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null; Write-Host '[OK] Task AuraPOS_Frontend da duoc tao.' }"

echo [4/4] Dang tao Task tu dong khoi dong Mobile Web App...
schtasks /delete /tn "AuraPOS_Mobile" /f >nul 2>&1
powershell -NoProfile -Command "& { $action = New-ScheduledTaskAction -Execute 'php' -Argument '-S 0.0.0.0:8088' -WorkingDirectory 'd:\Sale\mobile_app\build\web'; $trigger = New-ScheduledTaskTrigger -AtStartup; $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest; Register-ScheduledTask -TaskName 'AuraPOS_Mobile' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null; Write-Host '[OK] Task AuraPOS_Mobile da duoc tao.' }"

echo.
echo --- Khoi dong tat ca ngay bay gio ---
echo Dang chay MariaDB...
schtasks /run /tn "AuraPOS_MariaDB" >nul 2>&1
timeout /t 5 /nobreak >nul

echo Dang chay Laravel...
schtasks /run /tn "AuraPOS_Laravel" >nul 2>&1
timeout /t 3 /nobreak >nul

echo Dang chay Frontend...
schtasks /run /tn "AuraPOS_Frontend" >nul 2>&1
timeout /t 3 /nobreak >nul

echo Dang chay Mobile App...
schtasks /run /tn "AuraPOS_Mobile" >nul 2>&1

echo.
echo ========================================================
echo [HOAN TAT] Da cai dat thanh cong!
echo.
echo Tu nay moi lan khoi dong Windows, he thong se tu dong:
echo   1. Bat MariaDB (database)
echo   2. Bat Laravel backend (:8000)
echo   3. Bat Web frontend (:5173)  
echo   4. Bat Mobile app (:8088)
echo.
echo Truy cap: http://localhost:5173
echo Khong can mo XAMPP hay chay bat ky script nao them!
echo ========================================================
echo.
pause
