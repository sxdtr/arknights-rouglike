@echo off
setlocal
cd /d "%~dp0"
if exist joint-relay.pyz (set "app=joint-relay.pyz") else (set "app=relay.py")
if exist "runtime\python.exe" (
    "runtime\python.exe" -u "%app%" %*
) else (
    where python >nul 2>nul
    if errorlevel 1 (py -3 "%app%" %*) else (python "%app%" %*)
)
if errorlevel 1 (
    echo See README.md for Python and network settings.
    pause
    exit /b 1
)
