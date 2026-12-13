@echo off
powershell.exe -NoProfile -File "%~dp0Install.ps1" -Restore %*
if errorlevel 1 pause
