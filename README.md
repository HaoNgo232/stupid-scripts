# My stupid scripts

Tiny Windows scripts I wrote for myself. Probably useful to nobody else.

- **`shutdown_timer.bat`** + `shutdown_timer.ps1` — asks how many minutes, shows a countdown with a progress bar, then shuts the PC down. `Ctrl+C` cancels.
- **`ram_log.bat`** + `ram_log.ps1` — samples RAM usage and top processes every 2 s into `logs/ram_<timestamp>.csv`. Press Q/Esc (or Ctrl+C) to stop; it then writes a short Markdown summary `logs/ram_<timestamp>.md` and prints both paths. Run `ram_log.bat 5` for a 5 s interval.
- **`screen_off.bat`** + `screen_off.ps1` — turns the monitor off and keeps everything running. Small bumps won't wake it: move the mouse 150px or hold a key for 1s. Tune `ThresholdPx` / `HoldMs` at the top of the `.ps1`.

Keep each `.bat` next to its `.ps1`. That's all.
