@echo off
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0capture_screenshot.ps1" -Pause
if errorlevel 9009 pause
