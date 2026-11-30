@echo off
chcp 65001 >nul
title QUAN TRA - Dang khoi dong he thong...
cd /d d:\Sale

echo ========================================================
echo   DANG KHOI DONG HE THONG QUAN TRA POS
echo ========================================================
echo.

:: Khoi dong tat ca dich vu chay ngam (doc lap, khong bi tat theo cua so nay)
call "d:\Sale\start_aura_pos.bat"

:: Cho cho den khi Backend + MySQL (/api/health) va Web Frontend (:5173) that su san sang
echo Dang cho CSDL MySQL va may chu san sang...
for /L %%i in (1,1,25) do (
    powershell -NoProfile -Command "try { $r1 = Invoke-WebRequest -Uri 'http://127.0.0.1:8000/api/health' -UseBasicParsing -TimeoutSec 2; $r2 = Invoke-WebRequest -Uri 'http://127.0.0.1:5173' -UseBasicParsing -TimeoutSec 2; if ($r1.StatusCode -eq 200 -and $r2.StatusCode -eq 200) { exit 0 } else { exit 1 } } catch { exit 1 }" >nul 2>&1
    if not errorlevel 1 goto :all_ready
    timeout /t 1 /nobreak >nul
)

:all_ready
echo [OK] He thong da san sang! Dang mo trinh duyet...
start "" "http://localhost:5173"
exit /b 0
