@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

:: 親ディレクトリ名を取得 [TicketNo]
for %%I in ("%~dp0.") do set "TicketNo=%%~nxI"

:: 現在日時を取得
for /f %%A in ('powershell -NoProfile -Command "Get-Date -Format yyyy/MM/dd"') do set Today=%%A
for /f %%A in ('powershell -NoProfile -Command "Get-Date -Format HH:mm:ss"') do set Now=%%A
set "CloseDateTime=%Today% %Now%"

:: readme.md の存在確認
if not exist "readme.md" (
    echo readme.md not found.
    echo This ticket cannot be closed.
    pause
    exit /b
)

echo.
echo --- Current readme.md ---
type readme.md
echo ------------------------
echo.

:: Close 確認
set /p confirm="This ticket will be closed. Continue? (y/n): "
if /i not "%confirm%"=="y" (
    echo Close operation cancelled.
    pause
    exit /b
)

:: すでに Close 済みか確認
findstr /c:"| Close |" readme.md | findstr /v "| Close |  |" > nul
if not errorlevel 1 (
    echo This ticket is already closed.
    pause
    exit /b
)

:: Close 行を更新
powershell -NoProfile -Command ^
 "(Get-Content readme.md) -replace '\| Close \|[ ]*\|','| Close | %CloseDateTime% |' | Set-Content readme.md -Encoding UTF8"

:: system.log に追記
echo %Today% %Now% Close >> system.log

echo.
echo Ticket %TicketNo% closed successfully.
pause
