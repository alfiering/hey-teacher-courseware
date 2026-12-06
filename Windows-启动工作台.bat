@echo off
rem Hey Teacher courseware workbench: start
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows\start.ps1"
exit /b %errorlevel%
