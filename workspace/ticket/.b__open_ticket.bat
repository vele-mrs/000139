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
SET /P "TicketNo_Input=Enter Ticket No.: "

REM 入力が空の場合は自動生成処理へ
IF "%TicketNo_Input%"=="" (
    GOTO :AUTO_GENERATE_TICKET
) ELSE (
    GOTO :MANUAL_INPUT_TICKET
)

REM **********************************
REM * A. 自動採番処理
REM **********************************
:AUTO_GENERATE_TICKET
ECHO Generating next available Ticket No...

REM 最大チケット番号の数値を保持する変数。初期値は0。
SET MaxNumValue=0
SET "MaxNumString="

REM **ロジック再修正**: dir /b /ad /o-n で全てのディレクトリを数値降順にソート 
REM 実行ディレクトリ内のディレクトリをすべて取得し、正規のチケット番号形式に一致するものだけを抽出
FOR /F "tokens=*" %%D IN ('dir /b /ad /o-n "%SCRIPT_DIR%\#*" 2^>nul') DO (
    SET "DIR_NAME=%%D"
    
    REM ディレクトリ名が # + 6桁の数字 + 終了 (例: #000123) の形式か正規表現風にチェック
    REM CMDには正規表現がないため、文字列長とワイルドカードでチェック
    IF "!DIR_NAME:~0,1!"=="#" (
        IF "!DIR_NAME:~7!"=="" (
            REM #を除いた数字部分 (例: 000123) を取得
            SET "NUM_STR=!DIR_NAME:~1!"
            
            REM 念のため、それが純粋な数字であるかチェック（CMDでは完全な数字チェックは困難なため、ここでは省略）
            
            SET "MaxNumString=!NUM_STR!"
            GOTO :MaxNumFound_Auto
        )
    )
)

:MaxNumFound_Auto
REM MaxNumStringが空でない場合（チケットフォルダが見つかった場合）のみ処理
IF DEFINED MaxNumString (
    REM 先頭に1をつけてから1000000を引くことで、強制的に10進数計算を行い0埋めを除去する
    SET /A MaxNumValue = 1!MaxNumString! - 1000000
)

REM 次のチケットNoを計算
SET /A NEXT_NUM = MaxNumValue + 1

REM 6桁ゼロ埋め処理 (例: 124 -> 000124)
SET "PADDED_NUM=000000!NEXT_NUM!"
SET "NextTicketNum=!PADDED_NUM:~-6!"

REM 最終的な[TicketNo]に#を付与
SET "TicketNo=#!!NextTicketNum!"

GOTO :INPUT_CONTINUE

REM **********************************
REM * B. 手動入力処理
REM **********************************
:MANUAL_INPUT_TICKET
REM チケットNoを6桁ゼロ埋めし、#を付与する
SET "PADDED_NUM=000000!TicketNo_Input!"
REM 右端から6文字を抽出
SET "TicketNo_Padded=!PADDED_NUM:~-6!"
REM [TicketNo]に#を付与
SET "TicketNo=#!!TicketNo_Padded!"

GOTO :INPUT_CONTINUE

REM **********************************
REM * C. 共通処理
REM **********************************
:INPUT_CONTINUE
ECHO Ticket No. set to: %TicketNo%

SET /P "Tracker=Enter Tracker: "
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

SET "README_MD=%TARGET_DIR%\readme.md"
SET "SYSTEM_LOG=%TARGET_DIR%\system.log"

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

REM Overviewに含まれるファイル名に使用できない文字を置換/除去を強化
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
SET "Overview_Safe=!Overview_Safe:&=!"
SET "Overview_Safe=!Overview_Safe:(=!"
SET "Overview_Safe=!Overview_Safe:)=!"
SET "Overview_Safe=!Overview_Safe:;=!"
SET "Overview_Safe=!Overview_Safe:'=!"

REM LNKファイル名とターゲットディレクトリを変数として定義
SET "LNK_FILENAME=lnk_!TicketNo!_!Open!_!Overview_Safe!.lnk"
SET "TARGET_PATH=%SCRIPT_DIR%"

REM PowerShellにコマンドをパイプ（標準入力）で渡すことで引用符問題を回避
(
    ECHO $s = New-Object -COM WScript.Shell
    ECHO $lnkPath = "%TARGET_PATH%%LNK_FILENAME%"
    ECHO $targetPath = "%TARGET_PATH%"
    ECHO $sL = $s.CreateShortcut($lnkPath)
    ECHO $sL.TargetPath = $targetPath
    ECHO $sL.Save()
) | PowerShell -ExecutionPolicy Bypass -NoProfile -Command "-"

ECHO Shortcut created.

ECHO.
ECHO Process completed successfully!

REM ==================================
REM 8. Pause for User Input
REM ==================================
ECHO Press any key to close this window...
PAUSE > NUL

ENDLOCAL
GOTO :EOF