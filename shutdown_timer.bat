@echo off
title Shutdown Timer
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0shutdown_timer.ps1"
echo.
pause
