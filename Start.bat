@echo off
title llama-server Launcher
cd /d "%~dp0"
start "" /wait /b powershell -ExecutionPolicy Bypass -File "launcher\launcher.ps1"
pause
