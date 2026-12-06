@echo off
rem Hey Teacher courseware workbench: install (run once)
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows\install.ps1"
exit /b %errorlevel%
