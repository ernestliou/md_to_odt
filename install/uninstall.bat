@echo off
rem ==============================================================================
rem  md_to_odt Toolkit - PATH Uninstaller Script (Windows Batch)
rem  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
rem  Licensed under the MIT License.
rem ==============================================================================
setlocal
chcp 65001 >nul

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$shellDir = (Resolve-Path '%~dp0..\shell').Path; $rootDir = (Resolve-Path '%~dp0..').Path; $installDir = (Resolve-Path '%~dp0').Path; $curDirs = @($shellDir, $rootDir, $installDir); $p = [Environment]::GetEnvironmentVariable('Path', 'User'); if (-not $p) { Write-Host '[INFO] User PATH 目前為空。'; exit 0 }; $list = ($p -split ';') | Where-Object { $_.Trim() -ne '' }; $removed = @(); $newList = @(); foreach ($item in $list) { if ($curDirs -contains $item -or $item -match '(?i)[\\/]md_to_odt([\\/](shell|install))?$') { $removed += $item } else { $newList += $item } }; if ($removed.Count -eq 0) { Write-Host '[INFO] User PATH 中未找到任何 md_to_odt 相關目錄設定。' } else { foreach ($r in $removed) { Write-Host ('[SUCCESS] 已移除路徑: ' + $r) }; $newPath = $newList -join ';'; [Environment]::SetEnvironmentVariable('Path', $newPath, 'User'); Write-Host '[SUCCESS] User PATH 已清理完成！' }"

echo.
echo [INFO] 請重新開啟 CMD / PowerShell 視窗以套用新的環境變數。
if "%~1"=="" pause
