@echo off
rem Hey Teacher courseware workbench: set DeepSeek API key
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows\set_key.ps1"
exit /b %errorlevel%
