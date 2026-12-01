@echo off
chcp 65001 >nul
echo ========================================================
echo   CAI DAT TU DONG KHOI DONG QUAN TRA POS CUNG WINDOWS
echo   (Su dung Task Scheduler + Startup - khong can XAMPP)
echo ========================================================
echo.

:: Kiem tra quyen Admin
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [!] Can quyen Administrator. Dang yeu cau quyen...
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: Tu dong tim duong dan PHP va NPM (chay on dinh voi tai khoan SYSTEM)
set "PHP_EXE=php"
if exist "D:\php-8.5.1-nts-Win32-vs17-x64\php.exe" set "PHP_EXE=D:\php-8.5.1-nts-Win32-vs17-x64\php.exe"
if "%PHP_EXE%"=="php" if exist "C:\xampp\php\php.exe" set "PHP_EXE=C:\xampp\php\php.exe"

set "NPM_CMD=npm.cmd"
if exist "C:\Program Files\nodejs\npm.cmd" set "NPM_CMD=C:\Program Files\nodejs\npm.cmd"

:: Copy file khoi dong ngam vao thu muc Startup cua Windows
set "STARTUP_DIR=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup"
if exist "d:\Sale\start_aura_pos_silent.vbs" (
    copy /Y "d:\Sale\start_aura_pos_silent.vbs" "%STARTUP_DIR%\AuraPOS_AutoStart.vbs" >nul
    echo [OK] Da cap nhat Startup Windows: AuraPOS_AutoStart.vbs
)

echo [1/4] Dang tao Task tu dong khoi dong MariaDB...
schtasks /delete /tn "AuraPOS_MariaDB" /f >nul 2>&1
powershell -NoProfile -Command "& { $action = New-ScheduledTaskAction -Execute 'C:\xampp\mysql\bin\mysqld.exe' -Argument '--defaults-file=C:\xampp\mysql\bin\my.ini' -WorkingDirectory 'C:\xampp\mysql\bin'; $trigger = New-ScheduledTaskTrigger -AtStartup; $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest; Register-ScheduledTask -TaskName 'AuraPOS_MariaDB' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null; Write-Host '[OK] Task AuraPOS_MariaDB da duoc tao.' }"

echo [2/4] Dang tao Task tu dong khoi dong Laravel Backend...
schtasks /delete /tn "AuraPOS_Laravel" /f >nul 2>&1
powershell -NoProfile -Command "& { $action = New-ScheduledTaskAction -Execute '%PHP_EXE%' -Argument 'artisan serve --host=0.0.0.0 --port=8000' -WorkingDirectory 'd:\Sale\backend'; $trigger = New-ScheduledTaskTrigger -AtStartup; $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest; Register-ScheduledTask -TaskName 'AuraPOS_Laravel' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null; Write-Host '[OK] Task AuraPOS_Laravel da duoc tao.' }"

echo [3/4] Dang tao Task tu dong khoi dong Frontend (Vite)...
schtasks /delete /tn "AuraPOS_Frontend" /f >nul 2>&1
powershell -NoProfile -Command "& { $action = New-ScheduledTaskAction -Execute '%NPM_CMD%' -Argument 'run dev -- --host' -WorkingDirectory 'd:\Sale\frontend'; $trigger = New-ScheduledTaskTrigger -AtStartup; $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest; Register-ScheduledTask -TaskName 'AuraPOS_Frontend' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null; Write-Host '[OK] Task AuraPOS_Frontend da duoc tao.' }"

echo [4/4] Dang tao Task tu dong khoi dong Mobile Web App...
schtasks /delete /tn "AuraPOS_Mobile" /f >nul 2>&1
powershell -NoProfile -Command "& { $action = New-ScheduledTaskAction -Execute '%PHP_EXE%' -Argument '-S 0.0.0.0:8088' -WorkingDirectory 'd:\Sale\mobile_app\build\web'; $trigger = New-ScheduledTaskTrigger -AtStartup; $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest; Register-ScheduledTask -TaskName 'AuraPOS_Mobile' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null; Write-Host '[OK] Task AuraPOS_Mobile da duoc tao.' }"

echo.
echo --- Khoi dong & kiem tra ket noi ---
call "d:\Sale\start_aura_pos.bat"
timeout /t 2 /nobreak >nul
for /f %%a in ('curl.exe -s -m 4 -o nul -w "%%{http_code}" http://127.0.0.1:8000/api/health 2^>nul') do set "HEALTH_CODE=%%a"
if "%HEALTH_CODE%"=="200" (
    echo [OK] Ket noi Backend + MySQL thanh cong!
) else (
    echo [WARN] Dich vu dang khoi dong, vui long bam icon QUAN TRA hoac CHAY_NGAY.bat
)

echo.
echo ========================================================
echo [HOAN TAT] Da cai dat thanh cong!
echo.
echo Tu nay moi lan khoi dong Windows, he thong se tu dong:
echo   1. Bat MariaDB (:3306)
echo   2. Bat Laravel Backend (:8000)
echo   3. Bat Web Frontend (:5173)
echo   4. Bat Mobile App (:8088)
echo.
echo Truy cap: http://localhost:5173 (hoac bam icon QUAN TRA)
echo ========================================================
echo.
pause
