# My stupid scripts

Tiny Windows scripts I wrote for myself. Probably useful to nobody else.

- **`shutdown_timer.bat`** + `shutdown_timer.ps1` — asks how many minutes, shows a countdown with a progress bar, then shuts the PC down. `Ctrl+C` cancels.
- **`ram_log.bat`** + `ram_log.ps1` — samples RAM usage and the top 10 processes every 1 s into a raw CSV at `logs/ram_<timestamp>.csv` (timestamps have milliseconds). Press Q/Esc (or Ctrl+C) to stop; it prints the CSV path (also copied to clipboard). Run `ram_log.bat 0.2` for a 0.2 s interval, or `ram_log.bat 5 20` for 5 s and top 20 processes.
- **`screen_off.bat`** + `screen_off.ps1` — turns the monitor off and keeps everything running. Small bumps won't wake it: move the mouse 150px or hold a key for 1s. Tune `ThresholdPx` / `HoldMs` at the top of the `.ps1`.

Keep each `.bat` next to its `.ps1`. That's all.
