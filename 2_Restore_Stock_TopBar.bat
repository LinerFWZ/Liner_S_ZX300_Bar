@echo off
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0patch_topbar_modA.ps1" -Mode restore -Pause
if errorlevel 9009 pause
