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

REM [Open] (内部管理・ショートカット用) yyyymmdd 形式
SET "Open=%YY%%MM%%DD%"

REM [OpenDateTime] (Readme/Log用) yyyymmdd hh:mm:ss 形式
SET "OpenDateTime=%YY%/%MM%/%DD% %HH%:%MI%:%SS%"

ECHO.

REM ==================================
REM 2. Get User Inputs
REM ==================================

REM ----------------------------------
REM 2-1. Input Ticket No
REM ----------------------------------
:INPUT_TICKET_NO
SET "TicketNo_Input="
SET /P "TicketNo_Input=Enter Ticket No. (Leave empty for auto-generation): "

IF "%TicketNo_Input%"=="" (
    GOTO :AUTO_GENERATE_TICKET
) ELSE (
    GOTO :MANUAL_INPUT_TICKET
)

REM 自動採番処理
:AUTO_GENERATE_TICKET
ECHO Generating next available Ticket No...

SET MaxNumValue=0
SET "MaxNumString="

REM 既存ディレクトリから最大番号を検索
FOR /F "tokens=*" %%D IN ('dir /b /ad /o-n "%SCRIPT_DIR%\#*" 2^>nul') DO (
    SET "DIR_NAME=%%D"
    IF "!DIR_NAME:~0,1!"=="#" (
        IF "!DIR_NAME:~7!"=="" (
            SET "NUM_STR=!DIR_NAME:~1!"
            SET "MaxNumString=!NUM_STR!"
            GOTO :MaxNumFound_Auto
        )
    )
)

:MaxNumFound_Auto
IF DEFINED MaxNumString (
    REM 10進数として計算するためにプレフィックスを付与して計算
    SET /A MaxNumValue = 1!MaxNumString! - 1000000
)

SET /A NEXT_NUM = MaxNumValue + 1
SET "PADDED_NUM=000000!NEXT_NUM!"
SET "NextTicketNum=!PADDED_NUM:~-6!"
SET "TicketNo=#!!NextTicketNum!"
GOTO :INPUT_TRACKER

REM 手動入力処理
:MANUAL_INPUT_TICKET
SET "PADDED_NUM=000000!TicketNo_Input!"
SET "TicketNo_Padded=!PADDED_NUM:~-6!"
SET "TicketNo=#!!TicketNo_Padded!"
GOTO :INPUT_TRACKER

REM ----------------------------------
REM 2-2. Input Tracker
REM ----------------------------------
:INPUT_TRACKER
ECHO Ticket No. set to: %TicketNo%
SET /P "Tracker=Enter Tracker (Tags, comma separated): "

REM ----------------------------------
REM 2-3. Select Type
REM ----------------------------------
:INPUT_TYPE
ECHO.
ECHO Available Types:
SET "TYPE_ROOT=%SCRIPT_DIR%#000000\type"

REM テンプレートディレクトリの存在確認
IF NOT EXIST "%TYPE_ROOT%" (
    ECHO Warning: Template directory #000000/type not found. Skipping type selection.
    SET "Type="
    GOTO :INPUT_OVERVIEW
)

REM タイプ一覧を表示
DIR /B /AD "%TYPE_ROOT%"
ECHO.

:RETRY_TYPE
SET "Type="
SET /P "Type=Enter Type: "

REM 入力が空でないか、かつ存在するディレクトリか確認
IF "%Type%"=="" GOTO :RETRY_TYPE
IF NOT EXIST "%TYPE_ROOT%\%Type%" (
    ECHO Invalid Type. Please select from the list above.
    GOTO :RETRY_TYPE
)

REM ----------------------------------
REM 2-4. Other Inputs
REM ----------------------------------
:INPUT_OVERVIEW
ECHO.
SET /P "Overview=Enter Overview: "
SET /P "ActionItem=Enter First Action Item: "

ECHO.

REM ==================================
REM 3. Create Directories & Copy Files
REM ==================================
ECHO Creating directories and copying templates...

SET "TARGET_DIR=%SCRIPT_DIR%%TicketNo%"

REM チケットディレクトリ作成
IF NOT EXIST "%TARGET_DIR%" (
    MD "%TARGET_DIR%"
)

REM タイプのテンプレートをコピー (存在する場合)
IF DEFINED Type (
    IF EXIST "%TYPE_ROOT%\%Type%" (
        ECHO Copying template from %Type%...
        XCOPY "%TYPE_ROOT%\%Type%\*" "%TARGET_DIR%\" /E /I /Y /Q
    )
)

REM 基本サブディレクトリの作成 (テンプレートに含まれていない場合用)
IF NOT EXIST "%TARGET_DIR%\01_Input" MD "%TARGET_DIR%\01_Input"
IF NOT EXIST "%TARGET_DIR%\02_Works" MD "%TARGET_DIR%\02_Works"
IF NOT EXIST "%TARGET_DIR%\03_Output" MD "%TARGET_DIR%\03_Output"

REM ==================================
REM 4. Create/Update readme.md
REM ==================================
ECHO Checking readme.md...

SET "README_MD=%TARGET_DIR%\readme.md"
SET "SYSTEM_LOG=%TARGET_DIR%\system.log"

REM system.log 初期生成
IF NOT EXIST "%SYSTEM_LOG%" (
    TYPE NUL > "%SYSTEM_LOG%"
)

REM readme.md 存在確認と更新判定
SET "UpdateFlag=Y"
IF EXIST "%README_MD%" (
    FOR %%I IN ("%README_MD%") DO SET "FileSize=%%~zI"
    IF NOT "!FileSize!"=="0" (
        ECHO.
        ECHO Current readme.md content:
        ECHO ----------------------------------------------------
        TYPE "%README_MD%"
        ECHO ----------------------------------------------------
        
        SET "UserChoice=n"
        SET /P "UserChoice=Overwrite content? (y/n) [n]: "
        IF /I "!UserChoice!"=="y" (
            SET "UpdateFlag=Y"
        ) ELSE (
            SET "UpdateFlag=N"
            ECHO Update skipped.
        )
    )
)

IF "%UpdateFlag%"=="Y" (
    ECHO Updating readme.md...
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
)

REM ==================================
REM 5. Append to system.log
REM ==================================
ECHO Appending to system.log...

REM 指定フォーマットで追記
ECHO %OpenDateTime% Open >> "%SYSTEM_LOG%"

REM ==================================
REM 6. Create Shortcut (.lnk)
REM ==================================
ECHO Creating shortcut file...

REM Overviewのファイル名使用不可文字を置換・削除
SET "Overview_Safe=!Overview: =_!"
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

SET "LNK_FILENAME=lnk_!TicketNo!_!Open!_!Overview_Safe!.lnk"
SET "TARGET_PATH=%SCRIPT_DIR%"

REM PowerShellでショートカット作成
(
    ECHO $s = New-Object -COM WScript.Shell
    ECHO $lnkPath = "%TARGET_PATH%%LNK_FILENAME%"
    ECHO $targetPath = "%TARGET_PATH%"
    ECHO $sL = $s.CreateShortcut($lnkPath)
    ECHO $sL.TargetPath = $targetPath
    ECHO $sL.Save()
) | PowerShell -ExecutionPolicy Bypass -NoProfile -Command "-"

ECHO.
ECHO Process completed successfully!
ECHO.
ECHO Press any key to close...
PAUSE > NUL
ENDLOCAL