@echo off
SETLOCAL ENABLEDELAYEDEXPANSION

REM 実行ディレクトリをカレントディレクトリに設定
SET "SCRIPT_DIR=%~dp0"
CD /D "%SCRIPT_DIR%"

REM ==================================
REM 1. Get Date and Time
REM ==================================
REM 現在の日時情報を取得
FOR /F "usebackq tokens=1-4 delims=/ " %%a IN (`echo %date%`) DO (
    SET "YY=%%a"
    SET "MM=%%b"
    SET "DD=%%c"
)
FOR /F "tokens=1-4 delims=:," %%a IN ("%time%") DO (
    SET "HH=%%a"
    SET "MI=%%b"
    SET "SS=%%c"
)

REM [Open] (内部管理用) yyyymmdd 形式
SET "Open=%YY%%MM%%DD%"

REM [yyyy/mm/dd hh:mm:ss] 形式
SET "OpenDateTime=%YY%/%MM%/%DD% %HH%:%MI%:%SS%"

ECHO.

REM ==================================
REM 2. Get User Inputs
REM ==================================
:INPUT_TICKET_NO
SET "TicketNo_Input="
SET /P "TicketNo_Input=Enter Ticket No. (Number only, or leave empty for auto-generation): "

REM 入力が空の場合は自動生成処理へ
IF "%TicketNo_Input%"=="" (
    ECHO Generating next available Ticket No...
    
    REM 最大チケット番号の数値を保持する変数
    SET MaxNumValue=0
    
    REM カレントディレクトリ内のチケットディレクトリ (#000000形式) を検索し、最大番号を抽出
    FOR /D %%D IN ("#??????") DO (
        REM ディレクトリ名から#を除いた6桁の数字部分を取得 (例: 000123)
        SET "NUM_STR=%%~nD"
        SET "NUM_STR=!NUM_STR:~1!"
        
        REM SET /Aで数値として評価し、先頭のゼロを無視して数値CURRENT_NUMに変換
        SET /A CURRENT_NUM = !NUM_STR!
        
        REM 最大値と比較し、更新
        IF !CURRENT_NUM! GTR !MaxNumValue! SET /A MaxNumValue=!CURRENT_NUM!
    )
    
    REM 次のチケットNoを計算
    SET /A NEXT_NUM = MaxNumValue + 1
    
    REM 6桁ゼロ埋め処理 (例: 124 -> 000124)
    SET "PADDED_NUM=000000!NEXT_NUM!"
    SET "NextTicketNum=!PADDED_NUM:~-6!"
    
    REM 最終的な[TicketNo]に#を付与
    SET "TicketNo=#!!NextTicketNum!"
    
) ELSE (
    REM 入力があった場合、ゼロ埋めと#を付与
    REM チケットNoを6桁ゼロ埋めし、#を付与する
    SET "PADDED_NUM=000000!TicketNo_Input!"
    REM 右端から6文字を抽出
    SET "TicketNo_Padded=!PADDED_NUM:~-6!"
    REM [TicketNo]に#を付与
    SET "TicketNo=#!!TicketNo_Padded!"
)

ECHO Ticket No. set to: %TicketNo%

SET /P "Tracker=Enter Tracker/Tags (comma-separated): "
SET /P "Overview=Enter Overview: "
SET /P "ActionItem=Enter First Action Item: "

ECHO.

REM ==================================
REM 3. Create Directories
REM ==================================
ECHO Creating directories...

REM [TicketNo]（例: #000123）をディレクトリ名として使用
SET "TARGET_DIR=%SCRIPT_DIR%%TicketNo%"
IF NOT EXIST "%TARGET_DIR%" (
    REM チケットNoのディレクトリを作成
    MD "%TARGET_DIR%"
)

REM サブディレクトリを順に作成（存在する場合は何もしない）
IF NOT EXIST "%TARGET_DIR%\01_Input" MD "%TARGET_DIR%\01_Input"
IF NOT EXIST "%TARGET_DIR%\02_Works" MD "%TARGET_DIR%\02_Works"
IF NOT EXIST "%TARGET_DIR%\03_Output" MD "%TARGET_DIR%\03_Output"

REM ==================================
REM 4. Create Files
REM ==================================
ECHO Creating core files...

SET "TICKET_TXT=%TARGET_DIR%\ticket.txt"
SET "README_MD=%TARGET_DIR%\readme.md"
SET "SYSTEM_LOG=%TARGET_DIR%\system.log"

REM ticket.txtの生成 (存在しない場合のみ)
IF NOT EXIST "%TICKET_TXT%" (
    ECHO %TicketNo% > "%TICKET_TXT%"
)

REM readme.mdの生成 (ファイルサイズ0として初期生成)
IF NOT EXIST "%README_MD%" (
    TYPE NUL > "%README_MD%"
)

REM system.logの生成 (ファイルサイズ0として初期生成)
IF NOT EXIST "%SYSTEM_LOG%" (
    TYPE NUL > "%SYSTEM_LOG%"
)

REM ==================================
REM 5. Update readme.md
REM ==================================
ECHO Checking readme.md status...

REM ファイルサイズをチェック
FOR %%I IN ("%README_MD%") DO SET "FileSize=%%~zI"

SET "UpdateFlag=Y"
IF NOT "%FileSize%"=="0" (
    ECHO.
    ECHO Current readme.md content:
    ECHO ----------------------------------------------------
    TYPE "%README_MD%"
    ECHO ----------------------------------------------------
    
    REM ユーザーに更新可否を確認
    SET /P "UpdateFlag=Overwrite content? (y/n) [n]: "
    IF /I "%UpdateFlag%"=="y" (
        SET "UpdateFlag=Y"
    ) ELSE (
        SET "UpdateFlag=N"
        ECHO Update skipped.
    )
)

IF /I "%UpdateFlag%"=="Y" (
    ECHO Updating readme.md...
    
    REM readme.mdの内容を上書き生成
    (
    ECHO ^| ^| ^|
    ECHO ^| :--- ^| :--- ^|
    ECHO ^| Ticket ^| %TicketNo% ^|
    ECHO ^| Tags ^| %Tracker% ^|
    ECHO ^| PIC ^| S.Aoki ^|
    ECHO ^| Open ^| %OpenDateTime% ^|
    ECHO ^| Close ^|  ^|
    ECHO ^| Overview ^| %Overview% ^|
    ECHO ^| Description ^|  ^|
    ECHO.
    ECHO ^* [ ] %ActionItem%
    ) > "%README_MD%"
    
    ECHO readme.md updated.
)

REM ==================================
REM 6. Append to system.log
REM ==================================
ECHO Appending to system.log...

REM system.logの最後尾に日時と「Open」を追記
ECHO %YY%/%MM%/%DD% %HH%:%MI%:%SS% Open >> "%SYSTEM_LOG%"

ECHO system.log updated.

REM ==================================
REM 7. Create Shortcut (.lnk)
REM ==================================
ECHO Creating shortcut file...

REM Overviewに含まれるファイル名に使用できない文字を置換/除去
SET "Overview_Safe=%Overview: =_%"
SET "Overview_Safe=!Overview_Safe:,=_!"
SET "Overview_Safe=!Overview_Safe:\=!"
SET "Overview_Safe=!Overview_Safe:/=!"
SET "Overview_Safe=!Overview_Safe::=!"
SET "Overview_Safe=!Overview_Safe:*=!"
SET "Overview_Safe=!Overview_Safe:?=!"
SET "Overview_Safe=!Overview_Safe:<=!"
SET "Overview_Safe=!Overview_Safe:>=!"
SET "Overview_Safe=!Overview_Safe:^=!"
SET "Overview_Safe=!Overview_Safe:|=!"
SET "Overview_Safe=!Overview_Safe:""=!"
SET "Overview_Safe=!Overview_Safe:&=!"

SET "LNK_FILENAME=lnk_%TicketNo%_%Open%_!Overview_Safe!.lnk"

REM PowerShellを使ってショートカットを作成
REM リンク先は.open_ticket.batを実行したディレクトリ
SET "PWS_CMD="^$s^=^(New-Object -COM WScript.Shell^); ^$sL^=^$s.CreateShortcut^(^\"%SCRIPT_DIR%!LNK_FILENAME!^\"^); ^$sL.TargetPath^=^\"%SCRIPT_DIR%\^"; ^$sL.Save^(^)"
PowerShell -ExecutionPolicy Bypass -Command "!PWS_CMD!"

ECHO Shortcut created: %LNK_FILENAME%

ECHO.
ECHO Process completed successfully! 🤗

ENDLOCAL
GOTO :EOF