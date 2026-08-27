@echo off
rem ==============================================================================
rem  md_to_odt Toolkit - Automated Build & Formatting Pipeline (Windows Batch)
rem  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
rem  Co-created by Ernest Liou & AI Assistant (Google DeepMind Antigravity)
rem  Licensed under the MIT License.
rem ==============================================================================
setlocal enabledelayedexpansion
chcp 65001 >nul

for %%a in (%*) do (
    if /i "%%~a"=="--help" goto SHOW_HELP
    if /i "%%~a"=="-h" goto SHOW_HELP
)
goto MAIN

:SHOW_HELP
echo Markdown 轉 DOCX / ODT 自動化編譯與排版系統 (run_md_to_odt.bat)
echo.
echo 使用方式 (Usage):
echo   .\md_to_odt\shell\run_md_to_odt.bat [TARGET_DIR] [MODE] [選項...]
echo   或加入 PATH 後直接執行: md_to_odt [TARGET_DIR] [MODE] [選項...]
echo.
echo 位置參數 (Positional Arguments):
echo   TARGET_DIR       指定欲掃描與轉檔的 Markdown 檔案目錄 (預設: 當前工作目錄)
echo   MODE             換行解析模式:
echo                      both / all - 混合模式 (硬換行 + 東亞折行) [預設]
echo                      hard       - 硬換行模式 (markdown+hard_line_breaks)
echo                      ea / east_asian - 東亞字元折行優化模式 (markdown+east_asian_line_breaks)
echo                      std / standard  - 標準 Markdown 模式 (markdown)
echo.
echo 選項 (Options):
echo   -h, --help       顯示此說明訊息並結束
echo   --docx, -docx    轉檔為 Microsoft Word (.docx) 格式 (預設)
echo   --odt, -odt      轉檔為 OpenDocument Text (.odt) 格式
echo   -f, --force      強制轉換模式 (包含 AGENTS.md 並且清理舊圖檔)
echo   --toc, -toc      顯式啟用目錄生成 (Table of Contents)
echo   --no-toc         顯式停用目錄生成 (預設)
echo   --toc-depth=N    指定目錄生成的層級深度 (預設: 3)
echo.
echo 範例 (Examples):
echo   .\md_to_odt\shell\run_md_to_odt.bat . hard
echo   .\md_to_odt\shell\run_md_to_odt.bat proposals hard --toc
echo   .\md_to_odt\shell\run_md_to_odt.bat . hard --odt
echo   .\md_to_odt\shell\run_md_to_odt.bat . hard --force
exit /b 0

:MAIN
set "SCRIPT_DIR=%~dp0"
for %%i in ("%~dp0..") do set "ROOT_DIR=%%~fi"
set "SCRIPTS_DIR=!ROOT_DIR!\scripts"
set "REFDOC_DIR=!ROOT_DIR!\refdoc"
set "LOGS_DIR=!ROOT_DIR!\logs"
set "PNGS_DIR=!ROOT_DIR!\pngs"
echo [INFO] 正在檢查必要軟體與套件環境...

:: 1. 檢查並自動安裝 Python (建議 Python 3.14.*)
set "PYTHON_CMD="
where python >nul 2>nul
if !errorlevel! equ 0 (
    set "PYTHON_CMD=python"
) else (
    where python3 >nul 2>nul
    if !errorlevel! equ 0 (
        set "PYTHON_CMD=python3"
    ) else (
        where py >nul 2>nul
        if !errorlevel! equ 0 (
            set "PYTHON_CMD=py"
        )
    )
)

if not defined PYTHON_CMD (
    echo [WARN] 未偵測到 Python 3，正在透過 winget 自動安裝 Python 3.14...
    where winget >nul 2>nul
    if !errorlevel! equ 0 (
        winget install Python.Python.3.14 --accept-source-agreements --accept-package-agreements
        set "PYTHON_CMD=python"
    ) else (
        echo [ERROR] 系統缺乏 Python 且未安裝 winget，請先手動安裝 Python 3.14。
    )
) else (
    for /f "tokens=*" %%v in ('!PYTHON_CMD! --version 2^>^&1') do echo [INFO] 已偵測到 %%v
)

:: 2. 檢查並自動安裝 Node.js / npm
where npm >nul 2>nul
if !errorlevel! neq 0 (
    echo [WARN] 未偵測到 Node.js / npm，正在透過 winget 自動安裝 Node.js LTS...
    where winget >nul 2>nul
    if !errorlevel! equ 0 (
        winget install OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
    ) else (
        echo [ERROR] 系統缺乏 npm 且未安裝 winget，請先手動安裝 Node.js。
        exit /b 1
    )
) else (
    for /f "tokens=*" %%v in ('npm --version 2^>^&1') do echo [INFO] 已偵測到 npm v%%v
)

:: 3. 檢查並自動安裝 Pandoc
where pandoc >nul 2>nul
if !errorlevel! neq 0 (
    for /d %%d in ("%USERPROFILE%\AppData\Local\Microsoft\WinGet\Packages\JohnMacFarlane.Pandoc*") do (
        for /d %%s in ("%%d\pandoc-*") do (
            if exist "%%s\pandoc.exe" (
                set "PATH=%%s;!PATH!"
                echo [INFO] 自動偵測到並載入 Pandoc: "%%s"
            )
        )
    )
)
where pandoc >nul 2>nul
if !errorlevel! neq 0 (
    echo [WARN] 未偵測到 Pandoc，正在透過 winget 自動安裝 Pandoc...
    where winget >nul 2>nul
    if !errorlevel! equ 0 (
        winget install JohnMacFarlane.Pandoc --accept-source-agreements --accept-package-agreements
    ) else (
        echo [ERROR] 系統缺乏 pandoc 且未安裝 winget，請先安裝 pandoc 並設定 Path。
        exit /b 1
    )
) else (
    echo [INFO] 已確認 Pandoc 轉檔工具環境。
)

:: 4. 檢查並自動安裝 Chromium / Chrome
if not defined PUPPETEER_EXECUTABLE_PATH if exist "%LOCALAPPDATA%\Chromium\Application\chrome.exe" set "PUPPETEER_EXECUTABLE_PATH=%LOCALAPPDATA%\Chromium\Application\chrome.exe"
if not defined PUPPETEER_EXECUTABLE_PATH if exist "%LOCALAPPDATA%\Google\Chrome\Application\chrome.exe" set "PUPPETEER_EXECUTABLE_PATH=%LOCALAPPDATA%\Google\Chrome\Application\chrome.exe"
if not defined PUPPETEER_EXECUTABLE_PATH if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" set "PUPPETEER_EXECUTABLE_PATH=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
if not defined PUPPETEER_EXECUTABLE_PATH if exist "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe" set "PUPPETEER_EXECUTABLE_PATH=%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe"

if not defined PUPPETEER_EXECUTABLE_PATH (
    echo [WARN] 未偵測到 Chrome / Chromium，正在透過 winget 自動安裝 Google Chrome...
    where winget >nul 2>nul
    if !errorlevel! equ 0 (
        winget install Google.Chrome --accept-source-agreements --accept-package-agreements
        if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" set "PUPPETEER_EXECUTABLE_PATH=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
    )
)

if defined PUPPETEER_EXECUTABLE_PATH (
    echo [INFO] 已對接 Chrome/Chromium 執行檔: "!PUPPETEER_EXECUTABLE_PATH!"
) else (
    echo [WARN] 未能找到 Chrome/Chromium 執行檔，mermaid 流程圖繪製可能會受影響。
)

:: 5. 檢查與自動安裝 npm 套件 @mermaid-js/mermaid-cli
where mmdc >nul 2>nul
if !errorlevel! neq 0 (
    echo [INFO] @mermaid-js/mermaid-cli 未安裝，正在進行全域安裝...
    call npm install -g @mermaid-js/mermaid-cli
) else (
    echo [INFO] 已確認全域套件 @mermaid-js/mermaid-cli。
)

:: 6. 檢查與自動安裝 npm 套件 mermaid-filter
where mermaid-filter >nul 2>nul
if !errorlevel! neq 0 (
    echo [INFO] mermaid-filter 未安裝，正在進行全域安裝...
    call npm install -g mermaid-filter
) else (
    echo [INFO] 已確認全域套件 mermaid-filter。
)

:: 7. 設定 Mermaid 圖檔高畫質與解析度參數 (避免 ODT/DOCX 嵌入圖片模糊)
if not defined MERMAID_FILTER_SCALE set "MERMAID_FILTER_SCALE=3"
if not defined MERMAID_FILTER_WIDTH set "MERMAID_FILTER_WIDTH=950"
if not defined MERMAID_FILTER_FORMAT set "MERMAID_FILTER_FORMAT=png"

echo [INFO] 高畫質圖片設定: SCALE=!MERMAID_FILTER_SCALE!, WIDTH=!MERMAID_FILTER_WIDTH!, FORMAT=!MERMAID_FILTER_FORMAT!

:: 5. 解析命令列參數 (--docx / -docx, --odt / -odt, --force / -f, --toc, --no-toc, --toc-depth=N, TARGET_DIR, MODE, --help / -h)
set "OUTPUT_FORMAT=docx"
set "FORCE_CONVERT=false"
set "ENABLE_TOC=false"
set "TOC_DEPTH=3"
set "TARGET_DIR="
set "MODE="

for %%a in (%*) do (
    set "ARG=%%~a"
    if /i "!ARG!"=="--help" (
        goto SHOW_HELP
    ) else if /i "!ARG!"=="-h" (
        goto SHOW_HELP
    ) else if /i "!ARG!"=="--docx" (
        set "OUTPUT_FORMAT=docx"
    ) else if /i "!ARG!"=="-docx" (
        set "OUTPUT_FORMAT=docx"
    ) else if /i "!ARG!"=="--odt" (
        set "OUTPUT_FORMAT=odt"
    ) else if /i "!ARG!"=="-odt" (
        set "OUTPUT_FORMAT=odt"
    ) else if /i "!ARG!"=="--force" (
        set "FORCE_CONVERT=true"
    ) else if /i "!ARG!"=="-f" (
        set "FORCE_CONVERT=true"
    ) else if /i "!ARG!"=="--toc" (
        set "ENABLE_TOC=true"
    ) else if /i "!ARG!"=="-toc" (
        set "ENABLE_TOC=true"
    ) else if /i "!ARG!"=="--no-toc" (
        set "ENABLE_TOC=false"
    ) else if /i "!ARG:~0,12!"=="--toc-depth=" (
        set "ENABLE_TOC=true"
        set "TOC_DEPTH=!ARG:~12!"
    ) else (
        if not defined TARGET_DIR (
            set "TARGET_DIR=%%~a"
        ) else if not defined MODE (
            set "MODE=%%~a"
        )
    )
)

if "!TARGET_DIR!"=="" set "TARGET_DIR=%CD%"
if "!MODE!"=="" set "MODE=both"

set "PANDOC_FORMAT=markdown+hard_line_breaks+east_asian_line_breaks"
if /i "!MODE!"=="std" (
    set "PANDOC_FORMAT=markdown"
    echo [INFO] 使用標準 Markdown 模式 [markdown]
) else if /i "!MODE!"=="standard" (
    set "PANDOC_FORMAT=markdown"
    echo [INFO] 使用標準 Markdown 模式 [markdown]
) else if /i "!MODE!"=="hard" (
    set "PANDOC_FORMAT=markdown+hard_line_breaks"
    echo [INFO] 使用硬換行模式 [markdown+hard_line_breaks]
) else if /i "!MODE!"=="ea" (
    set "PANDOC_FORMAT=markdown+east_asian_line_breaks"
    echo [INFO] 使用東亞字元折行優化模式 [markdown+east_asian_line_breaks]
) else if /i "!MODE!"=="east_asian" (
    set "PANDOC_FORMAT=markdown+east_asian_line_breaks"
    echo [INFO] 使用東亞字元折行優化模式 [markdown+east_asian_line_breaks]
) else (
    echo [INFO] 使用混合模式 [markdown+hard_line_breaks+east_asian_line_breaks]
)

if "!FORCE_CONVERT!"=="true" echo [INFO] 強制轉換模式開啟 (--force)

echo [INFO] 開始搜尋目錄 "!TARGET_DIR!" 下的 .md 檔案並轉換為 .!OUTPUT_FORMAT!...

set count=0
for %%f in ("!TARGET_DIR!\*.md") do (
    set "FILENAME=%%~nxf"
    set "DOC_NAME=%%~nf"
    set "SKIP_FILE=false"
    
    if /i "!FILENAME!"=="AGENTS.md" if "!FORCE_CONVERT!"=="false" set "SKIP_FILE=true"
    if /i "!FILENAME!"=="GEMINI.md" if "!FORCE_CONVERT!"=="false" set "SKIP_FILE=true"

    if "!SKIP_FILE!"=="true" (
        echo [INFO] 跳過 "!FILENAME!" 轉換 [若需轉換請加入 --force 或 -f 參數]。
    ) else (
        set /a count+=1
        set "INPUT_MD=%%~ff"
        set "OUTPUT_FILE=%%~dpnf.!OUTPUT_FORMAT!"
        set "PNG_DIR=!PNGS_DIR!\!DOC_NAME!"
        if not exist "!PNG_DIR!" (
            mkdir "!PNG_DIR!"
        ) else if "!FORCE_CONVERT!"=="true" (
            del /q "!PNG_DIR!\*.png" 2>nul
        )
        set "MERMAID_FILTER_LOC=!PNG_DIR!"

        set "REF_DOC_ARG="
        if exist "!REFDOC_DIR!\custom_reference.!OUTPUT_FORMAT!" (
            set "REF_DOC_ARG=--reference-doc="!REFDOC_DIR!\custom_reference.!OUTPUT_FORMAT!""
            echo [INFO] 已檢測到 custom_reference.!OUTPUT_FORMAT!，自動啟用自訂樣式範本。
        ) else (
            echo [INFO] 未檢測到 custom_reference.!OUTPUT_FORMAT!，將使用系統預設範本。
        )

        set "TOC_ARG="
        if "!ENABLE_TOC!"=="true" (
            set "TOC_ARG=--toc --toc-depth=!TOC_DEPTH!"
            echo [INFO] 已啟用目錄生成 [層級: !TOC_DEPTH!]。
        )

        echo [BUILD] 正在轉換: "!INPUT_MD!" ==^> "!OUTPUT_FILE!" [圖檔保存至: "!PNG_DIR!"]
        pandoc "!INPUT_MD!" !REF_DOC_ARG! !TOC_ARG! -F mermaid-filter.cmd -f !PANDOC_FORMAT! -t !OUTPUT_FORMAT! --webtex -o "!OUTPUT_FILE!"
        
        if not exist "!LOGS_DIR!" mkdir "!LOGS_DIR!"
        if exist "mermaid-filter.err" move /y "mermaid-filter.err" "!LOGS_DIR!\!DOC_NAME!_mmf.err" >nul
        if exist "!TARGET_DIR!\mermaid-filter.err" move /y "!TARGET_DIR!\mermaid-filter.err" "!LOGS_DIR!\!DOC_NAME!_mmf.err" >nul
        
        set "PYTHON_CMD="
        where python >nul 2>nul
        if !errorlevel! equ 0 (
            set "PYTHON_CMD=python"
        ) else (
            where python3 >nul 2>nul
            if !errorlevel! equ 0 (
                set "PYTHON_CMD=python3"
            ) else (
                where py >nul 2>nul
                if !errorlevel! equ 0 (
                    set "PYTHON_CMD=py"
                )
            )
        )

        if defined PYTHON_CMD (
            echo [BUILD] 正在整理圖檔編號...
            !PYTHON_CMD! "!SCRIPTS_DIR!\organize_pngs.py" "!PNG_DIR!"
            if /i "!OUTPUT_FORMAT!"=="odt" (
                echo [BUILD] 正在修正圖片尺寸以符合頁面邊界...
                !PYTHON_CMD! "!SCRIPTS_DIR!\patch_odt_image_size.py" "!OUTPUT_FILE!"
                echo [BUILD] 正在修正公式字型為 Cambria Math [使用 Python]...
                !PYTHON_CMD! "!SCRIPTS_DIR!\patch_odt_math_fonts.py" "!OUTPUT_FILE!"
                echo [BUILD] 正在執行 MathML 符號相容性修正...
                !PYTHON_CMD! "!SCRIPTS_DIR!\patch_odt_mathml.py" "!OUTPUT_FILE!"
            )
        ) else (
            if /i "!OUTPUT_FORMAT!"=="odt" (
                echo [BUILD] 正在修正公式字型為 Cambria Math [使用 PowerShell]...
                powershell -NoProfile -ExecutionPolicy Bypass -File "!SCRIPTS_DIR!\patch_odt_math_fonts.ps1" -OdtPath "!OUTPUT_FILE!"
            )
        )
    )
)

if !count! equ 0 (
    echo [WARN] 在 "%TARGET_DIR%" 目錄下未找到任何 .md 檔案。
) else (
    echo [SUCCESS] 所有 .md 檔案皆已完成轉換為 .!OUTPUT_FORMAT! 檔案！
)

pause

