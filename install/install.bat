@echo off
rem ==============================================================================
rem  md_to_odt Toolkit - PATH Installer Script (Windows Batch)
rem  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
rem  Licensed under the MIT License.
rem ==============================================================================
setlocal
chcp 65001 >nul

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$shellDir = (Resolve-Path '%~dp0..\shell').Path; Write-Host ('[INFO] 目標目錄: ' + $shellDir); $p = [Environment]::GetEnvironmentVariable('Path', 'User'); $list = if ($p) { ($p -split ';') | Where-Object { $_.Trim() -ne '' } } else { @() }; $newList = @(); foreach ($item in $list) { if ($item -ieq $shellDir) { } elseif ($item -match '(?i)[\\/]md_to_odt([\\/](shell|install))?$') { Write-Host ('[INFO] 自動清理舊有路徑: ' + $item) } else { $newList += $item } }; $newList += $shellDir; $newPath = $newList -join ';'; [Environment]::SetEnvironmentVariable('Path', $newPath, 'User'); Write-Host ('[SUCCESS] 已成功將目錄加入 User PATH: ' + $shellDir);"

echo.
echo [INFO] 設定完成。請重新開啟 CMD / PowerShell 視窗以套用新的環境變數。
if "%~1"=="" pause
