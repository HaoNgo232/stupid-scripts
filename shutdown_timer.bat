@echo off
setlocal EnableDelayedExpansion
title Auto Shutdown

:ask
set "mins="
set /p "mins=Enter number of minutes (1-999999): "
if not defined mins goto ask
for /f "delims=0123456789" %%a in ("!mins!") do (
    echo Invalid input. Digits only.
    goto ask
)
:trim
if "!mins:~0,1!"=="0" (
    set "mins=!mins:~1!"
    goto trim
)
if not defined mins (
    echo Minutes must be greater than 0.
    goto ask
)
if not "!mins:~6!"=="" (
    echo Maximum is 999999 minutes.
    goto ask
)

set "MINS=!mins!"
title Auto Shutdown - !mins! minutes
echo Shutting down in !mins! minute(s). Press Ctrl+C to cancel.
powershell -NoProfile -Command "$total = [long]$env:MINS * 60; $end = (Get-Date).AddSeconds($total); while ($true) { $sec = [int][math]::Ceiling(($end - (Get-Date)).TotalSeconds); if ($sec -le 0) { break }; $ts = [TimeSpan]::FromSeconds($sec); Write-Host ('`rShutting down in: {0:D2}:{1:D2}:{2:D2} - Press Ctrl+C to cancel' -f [int]$ts.TotalHours, $ts.Minutes, $ts.Seconds) -NoNewline; Start-Sleep -Milliseconds 200 }; Write-Host ''; Write-Host 'Shutting down now...'; Stop-Computer -Force"
pause
