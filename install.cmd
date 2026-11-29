@echo off
if /i "%~1"=="--terminal" goto terminal
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0wizard.ps1"
if errorlevel 1 pause
exit /b %ERRORLEVEL%
:terminal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0prepare-windows.ps1"
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" goto finish
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
set "RC=%ERRORLEVEL%"
:finish
if not "%RC%"=="0" if not "%RC%"=="2" echo Installation did not finish. Read the message above.
pause
exit /b %RC%
