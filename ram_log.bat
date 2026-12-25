@echo off
title RAM Logger
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ram_log.ps1" %*
echo.
pause
