@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

:: 現在日時を取得
for /f %%A in ('powershell -NoProfile -Command "Get-Date -Format yyyy/MM/dd"') do set Today=%%A
for /f %%A in ('powershell -NoProfile -Command "Get-Date -Format HH:mm:ss"') do set Now=%%A

:: system.log の存在確認
if not exist "system.log" (
    echo system.log not found.
    echo Log update aborted.
    pause
    exit /b
)

:: ユーザー入力
set /p Description="[Description] : "

if "%Description%"=="" (
    echo Description is empty.
    echo Log update aborted.
    pause
    exit /b
)

:: system.log に追記
echo %Today% %Now% %Description% >> system.log

echo.
echo Log updated successfully.
pause
