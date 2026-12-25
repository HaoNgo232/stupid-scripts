# My stupid scripts

Tiny Windows scripts I wrote for myself. Probably useful to nobody else.

- **`shutdown_timer.bat`** + `shutdown_timer.ps1` — asks how many minutes, shows a countdown with a progress bar, then shuts the PC down. `Ctrl+C` cancels.
- **`screen_off.bat`** + `screen_off.ps1` — turns the monitor off and keeps everything running. Small bumps won't wake it: move the mouse 150px or hold a key for 1s. Tune `ThresholdPx` / `HoldMs` at the top of the `.ps1`.

Keep each `.bat` next to its `.ps1`. That's all.
