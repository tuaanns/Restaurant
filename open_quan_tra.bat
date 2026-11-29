@echo off
title QUÁN TRÀ
call "d:\Sale\start_aura_pos.bat"

:: Cho toi da 15 giay cho Web san sang roi mo trinh duyet
for /L %%i in (1,1,15) do (
    netstat -ano | findstr "LISTENING" | findstr ":5173 " >nul 2>&1
    if not errorlevel 1 goto open_web
    timeout /t 1 /nobreak >nul
)
:open_web
start "" "http://localhost:5173"
exit /b 0
