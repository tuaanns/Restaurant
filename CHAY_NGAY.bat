@echo off
title QUAN TRA - Dang khoi dong...
cd /d d:\Sale

echo ========================================================
echo   DANG KHOI DONG HE THONG QUAN TRA POS
echo ========================================================
echo.

:: Khoi dong tat ca dich vu chay ngam (doc lap, khong bi tat theo cua so nay)
call "d:\Sale\start_aura_pos.bat"

:: Cho cho den khi Backend + MySQL (/api/health) va Web Frontend (:5173) san sang (dung curl rat nhanh)
echo Dang kiem tra CSDL MySQL va may chu...
for /L %%i in (1,1,20) do (
    set "H1=000"
    set "H2=000"
    for /f %%a in ('curl.exe -s -m 2 -o nul -w "%%{http_code}" http://127.0.0.1:8000/api/health 2^>nul') do set "H1=%%a"
    for /f %%b in ('curl.exe -s -m 2 -o nul -w "%%{http_code}" http://127.0.0.1:5173 2^>nul') do set "H2=%%b"
    call :check_ready
    if not errorlevel 1 goto :all_ready
    timeout /t 1 /nobreak >nul
)

:all_ready
echo [OK] He thong da san sang! Dang mo trinh duyet...
start "" "http://localhost:5173"
exit /b 0

:check_ready
if "%H1%"=="200" if "%H2%"=="200" exit /b 0
exit /b 1
