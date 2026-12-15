@echo off
setlocal
chcp 65001 >nul
python.exe -I -B -X utf8 "%~dp0phone_preview.py" --lan
if errorlevel 1 pause
endlocal
