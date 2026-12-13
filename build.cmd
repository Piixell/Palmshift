@echo off
cd /d "%~dp0"
python package.py
exit /b %errorlevel%
