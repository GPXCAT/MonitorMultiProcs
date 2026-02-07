@echo off
title 多程式自動監控服務 - 管理員模式
mode con cols=100 lines=30
color 0b

:: --- 自動取得管理員權限 ---
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"
if '%errorlevel%' NEQ '0' (
    echo 正在要求管理員權限以達到完全自動化...
    goto UACPrompt
) else ( goto gotAdmin )

:UACPrompt
    echo Set UAC = CreateObject^("Shell.Application"^) > "%temp%\getadmin.vbs"
    echo UAC.ShellExecute "%~s0", "", "", "runas", 1 >> "%temp%\getadmin.vbs"
    "%temp%\getadmin.vbs"
    exit /B

:gotAdmin
    if exist "%temp%\getadmin.vbs" ( del "%temp%\getadmin.vbs" )
    pushd "%CD%"
    CD /D "%~dp0"
:: -------------------------

set "scriptDir=%~dp0"
set "scriptName=MonitorMultiProcs.ps1"

echo =======================================================
echo    🚀 正在以「管理員權限」啟動監控腳本...
echo    (之後重啟 .exe 將自動執行，不再跳出提示)
echo =======================================================
echo.

:: 執行 PowerShell 並保持視窗開啟
powershell.exe -NoExit -ExecutionPolicy Bypass -File "%scriptDir%%scriptName%"