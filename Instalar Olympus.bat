@echo off
rem Double-click installer for Windows: runs windows\instalar-olympus.ps1 (see that file).
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows\instalar-olympus.ps1"
if errorlevel 1 pause
