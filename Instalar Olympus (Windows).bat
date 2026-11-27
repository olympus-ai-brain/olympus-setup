@echo off
rem Double-click installer for Windows: runs scripts\instalar-olympus.ps1 (see that file).
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\instalar-olympus.ps1"
if errorlevel 1 pause
