# Changelog

## [Unreleased]

### Added
- Skydive capsule: type a request or start voice, review action confirmations, and stop sharing without a separate Freefall window. `skydive voice` toggles screen and microphone sharing immediately; `skydive open` only opens the composer.
- Skydive searches running windows before launching apps, can switch between occupied workspaces, and shows why a session ended.
- Skydive copes with split screens: the active window stands out during a session, focus stops following the mouse, and it can list windows and move between them.
- Microphone in the sound popup: mute switch, input device list, a 0–100 % slider (the number turns amber under 45 %, too low to be heard) and a live input level, which opens the microphone only while the popup is open. The pill shows a microphone sign while a program uses it or it is muted; amber means muted or too low.
- Cmd+Tab app switcher (`Switcher.qml`): hold Cmd, tap Tab to walk the apps most recently used first (one entry per app), release Cmd to switch; Shift+Tab walks back. Driven by Hyprland binds through global shortcuts `quickshell:switcher-next`, `-prev` and `-commit` (the last on the modifier's release), so a key press spawns no process.
- Mission Control (`Overview.qml`): every workspace of the focused monitor as a card with live window thumbnails over a dimmed backdrop. Click a window to focus it, a card to switch to it; Esc or a click on the backdrop closes. `overview` IPC target: `qs -c kozyrek ipc call overview open|close|toggle` (bound to a 3-finger swipe up/down in hyprland.lua). Sends Lua dispatches, as the Lua config no longer parses `dispatch workspace N`.
- TV remote overlay (`Tv.qml`, `tv/tvd.py`, `tv/tvctl`) for CVTE / MHShare TVs: touchpad, d-pad, Back/Home/Menu, volume, keyboard control while it has focus. `tv` IPC target: `ipc call tv toggle` / `ipc call tv key volup`. See `docs/tv.md`.
- Screen mirroring to the TV: "Mirror my screen" in the TV overlay / `tvctl mirror on|off` (`tv/mirror.py`, a Cast Streaming sender for the TV's "Chrome Mirroring" receiver; VAAPI or x264 video, plus what the laptop plays as Opus). Mouse wheel over the touchpad sends d-pad Up/Down (scrolls pages); the apps strip scrolls with the wheel and no longer shows duplicates. See `docs/tv.md`.
- `tvctl yt <link|id>` and a "YouTube link" field in the TV overlay: open a YouTube video or playlist in the TV's own YouTube app (adb VIEW intent), streamed from YouTube, nothing sent from the laptop. "Mirror a window" button / `tvctl mirror window` (experimental, portal window picker).
- The TV overlay's touchpad now shows the TV's own screen live (`tv/view.py`: the TV's `screenrecord` over adb, decoded with ffmpeg; starts when the panel opens, stops when it closes; `tvctl view on|off|status`). Tap on the picture to click there, type in the text field to see it appear. See `docs/tv.md`.
- Timers and alarms in the clock dropdown. One field: `10m`, `1h30m`, `90s` or a bare `10` (minutes) start a timer, `07:30` sets an alarm for the next 07:30, and any text after it is the label; 5/10/30 min chips for the common cases. The pill shows the nearest one (⏳ countdown / ⏰ time) in place of the date. When one fires you get a critical notification (60 s) and a sound; alarms ring through do-not-disturb. Stored in `timers.json` in the state dir, so they survive a restart (one that came due while the bar was off rings when it starts). One-shot, no repeat.
- Call recorder pill (first in the right zone): click records the call (built-in mic through an on-demand WebRTC echo canceller + the speaker output), click again stops and asks "Turn recorded audio to text?". Yes transcribes locally with NeMo-Speech.cpp (Orukeet, a Parakeet TDT 0.6B v3 fine-tune, + Nemotron-3-Diarization; ru/en auto) with a progress fill in the pill and a "Transcript ready" notification; No deletes the recording. Transcripts go to `~/Calls/<date>/transcript.md` + `.json`; audio is deleted after 7 days; recordings stop at 1.5 h. See `docs/rec.md`.
- `rec` IPC target: `qs -c kozyrek ipc call rec toggle` (bound to Super+Alt+R).
- `Pill.qml`: optional `progress` fill and `edge` border colour.
- Dictation, macOS style: tap right Cmd (`bindr = SUPER, SUPER_R`), speak Russian and/or English, and the words are pasted into the focused window as they are recognized; tap again or stay silent for 10 s to stop. A frosted capsule at the bottom shows a live waveform, the latest words and the detected language (`Dictation.qml`, `dict/kozydict.py`). The clipboard is restored afterwards. Recognition runs on the laptop's CPU with Nemotron 3.5 ASR (streaming), loaded per dictation and freed after it. See `docs/dict.md`.
- `dict` IPC target: `qs -c kozyrek ipc call dict toggle`.
- `rec/nemo_speech.py`: interim transcripts (`stream(interim=True)` + `.text`).
- Screen recording pill next to the clock, visible while `wf-recorder` runs: blinking red camera, elapsed time, mic state. Click stops, right click toggles the mic. Reads `~/.local/bin/screenrec.sh status`, follows the recorder with `waitpid`, and survives a bar reload with the right time.
- Area recordings (`ScreenRecFrame.qml`): the screen outside the recorded rectangle is dimmed, a red ring sits just outside it, and a floating time / mic / Stop bar is placed outside it (above, else below, right, left). Nothing is drawn over the area, so the video stays clean; only the controls take input.
- `screenrec` IPC target: `qs -c kozyrek ipc call screenrec refresh`, called by `screenrec.sh` once the recorder is up.
- Call transcription on a GPU host: when its GPU is idle (under 20 % load, ≥ 2.5 GB VRAM free, no ComfyUI job), the diarization and ASR stages run there over one remote shell, else on the laptop as before; a 21 min call takes ~30 s instead of ~20 min. The host keeps the call only in the RAM of one memory-locked, non-dumpable process, writes nothing to disk, and drops it when the job ends, on Cancel, or 60 s after the laptop falls silent. Results are checkpointed on the laptop as they arrive; a lost link reconnects once, then the laptop finishes. The transcribing popup shows where it runs. Off until `~/.config/kozyrek/gpu-host` names the command that reaches the host (e.g. `ssh gpu-box`); setup: `rec/gpu-setup.sh`. See `docs/rec.md`.
- Ping pill next to Wi-Fi: round-trip to 1.1.1.1 every 5 s (one long-lived `ping -O`), so "Wi-Fi connected but no internet" is visible. It shows only while something is wrong (≥ 150 ms yellow, red "lost" for an unanswered probe, dim "offline" while there is no route) and for a minute after; otherwise the latency is a "Ping … · graph ›" line in the Wi-Fi popup. Click opens a latency graph with 10m / 30m / 1h / 3h / 8h / 24h / 3d ranges: bars are the average round-trip per column, red from the top is packet loss, hover a column for its time, avg, max and loss. History (every probe for the last hour, per-minute for 3 days) lives in `ping.json` in the state dir, saved every 5 min and on reload.
- КРЕПОСТНОЙ pill (`modules/Krepostnoy.qml`) for the unattended work agent: dim `⛓` while it listens, `⚒` with a progress fill while it works, then `✔ N коммитов · ТЫ НЕ НУЖЕН`, `¯\_(ツ)_/¯`, a pulsing `✋ ЗАБУКСОВАЛ · ПОМОГИ` or `☠ СМЕРТЬ В НИЩЕТЕ` until you open the popup; a lone `☠` when the unit is off. Reads `~/.local/state/krepostnoy/status.json` (override: `KOZYREK_KREPOSTNOY_STATUS`) and polls the `krepostnoy` user unit. Click lists the last 8 runs with `omp` (resume the session), `diff` and `✕` (hide the run, remembered in the shell state dir) buttons; right click starts/stops the unit.
- `kozyrec import <file>`: transcribe a call recorded elsewhere, e.g. by a Samsung phone's built-in call recorder. The file becomes a single-track session and the pill asks "Turn recorded audio to text?" as after a laptop call; speakers are Speaker 1..N (no "Me"). See `docs/rec.md`.
- omp chat pill (`modules/Collab.qml`, `Collab.qml`, `collab/`): follow omp Collab sessions from the bar as tabs: live transcript (streaming text, thinking, tool calls with output, images), subagents and their transcripts (kill / revive / message), a message box, Stop, and the agent's `ask` questions. Sessions are listed from the hosts in `~/.config/kozyrek/collab-hosts` (`label = command`, e.g. `ssh my-server`) or joined from a pasted link; nothing is joined automatically. Notifications when a watched session finishes a turn, asks something or ends. The helper (`collab/kozyrek-collab.ts`, Bun, omp's own guest code vendored in `collab/vendor/`) runs as the `kozyrek-collab` user unit, keeps room links in memory only, and survives bar reloads. `collab` IPC target: `ipc call collab toggle`. See `docs/collab.md`.

### Changed
- Switched original kozyrek material from MIT to [MITNC-1.0](LICENSE). Third-party terms are unchanged.
- macOS motion: bar popups fade in while dropping a few pixels into place; a new notification slides in from the right and the others glide into place when one goes away.
- Panels are translucent like macOS: `Theme.bg` drops to 75 % opacity (notifications, the OSD, bar popups, the TV panel), and Hyprland blurs what is behind the notifications, the OSD and the TV panel. The OSD sits top-centre under the bar instead of near the bottom, with a white level bar.
- The bar looks like the macOS menu bar: one 30 px frosted strip across the top with a hairline under it, flat items that only light up on hover or while their popup is open (a module's `edge` border still shows), an Arch logo for the power menu, the window title in semi-bold, and the clock as one line (weather · date or next timer · time) at the right end. The centre only holds the screen-recording pill while it records. New `Theme.barBg`, `Theme.pillRadius`; the blur behind the strip is a Hyprland layer rule on namespace `kozyrek`.
- Fewer pills on a normal day: DND shows only while it is on (Super+, turns it on), the keyboard layout only when it is not EN.
- "Show hidden icons", Windows 7 style (`modules/Overflow.qml`): a chevron at the start of the right zone holds the call recorder, КРЕПОСТНОЙ, the omp chat, the TV button and the tray icons in its popup. Each steps back to its own place on the bar while it has something to say (`Pill.loud`: a call recording or transcribing, the agent working or waiting on you, a chat session working, asking or unread, the TV overlay open). A popup opened from inside the chevron hangs off the chevron.
- The Bluetooth pill is icon only; the connected device's name is in its popup.
- The recording popup says "The recording stays on this laptop." instead of "Local only: nothing leaves this laptop.", which is no longer true of transcription.
- Notification popups are shown over fullscreen windows (games); they were hidden until you left fullscreen.
- Critical notifications go away after 15 s (or the sender's own timeout) instead of staying until clicked.

### Fixed
- Clicking a workspace in the bar switches to it again. Quickshell's `activate()` sends the legacy `workspace N` dispatch, which Hyprland's Lua config no longer parses; the click now sends `hl.dsp.focus({ workspace = … })`.
- Tray icons (NetBird, Telegram…) show in the chevron's popup after a fresh start again. They took their place but were not drawn until a config reload, because the tray row was moved into the popup before its icons arrived; the tray is now declared in the popup.
- TV remote: a press on the touchpad now puts the TV's cursor exactly there (within 1 px) and clicks there. The TV moves its cursor by how far the finger moves, not to where it touches, so a press used to continue from wherever the cursor was left; `tvd` now drags to the top-left corner first (the cursor clamps there) and on to the target in the same gesture.
- Opening the transcript from the "Transcript ready" notification now clears the pill too (it kept offering to open the transcript). The action dismisses only that session, so a late click never clears a newer call; new IPC `rec refresh` makes the pill re-read the state.
- The clock no longer slides under the right zone when it grows into the middle (a connected Bluetooth device's name): the centre zone stays centred while it fits and otherwise sits between the side zones.
- …and when both side zones together leave no room for it, the window title now gives way (elides, hides under 80 px) instead of the clock being pushed under the right zone's first pill.
- Bar popups (tray menus, Wi-Fi, volume…) open over a maximized window such as kitty again. They were hidden because the workspace's `hasfullscreen` is also true for maximize (`fullscreen 1`); "fullscreen" now means Hyprland's real fullscreen (mode bit 2) only.
- Call recorder: the other side of a call is recorded in full again. When the call app (Google Meet in Chrome) pulled PipeWire down to short cycles, the speaker-output track kept only ~21 ms of every ~120 ms and the transcript credited the remote speaker's words, heard through the mic, to "Me". The recorder's PipeWire inputs now negotiate 32 buffers instead of 2 (`min-buffers=32` in `rec/capture.py`); under the same conditions the loss went from 3 of 6 runs to 0 of 12.

## [0.1.4] - 2026-09-23

### Added
- Volume pill in the right zone: level and mute state; click opens a mute switch and a 0–150 % slider, right click toggles mute, scroll steps by 5 %.

## [0.1.3] - 2026-09-23

### Added
- `dnd` IPC target: `qs -c kozyrek ipc call dnd toggle` flips do-not-disturb from a hotkey.

## [0.1.2] - 2026-09-23

### Added
- Keyboard layout pill (EN/RU) in the right zone; click cycles the layout.

### Fixed
- Volume keys no longer unmute: the OSD showed "unmuted" after lowering the volume while muted.

## [0.1.1] - 2026-09-21

### Fixed
- OSD (volume/brightness/keyboard) is shown over fullscreen windows; it was hidden together with the popups.

## [0.1.0] - 2026-09-07
- Initial release: bar (power, workspaces with app icons, window title, zhor,
  clock/calendar/weather, VPN, DND, wifi, bluetooth, battery, tray),
  notification daemon with popups, IPC-driven OSD.
