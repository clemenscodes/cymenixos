# Settings

A working note of 2026-12-12, which decides nothing. The owner stated that every behaviour must be
declared through settings instead of being fixed inside an adapter, and that settings are missing in
every adapter and port. Four inventories below list about 830 values that adapters fix today, each
with its location, a proposed setting and the value of today, which moves into the layer of the owner
or into the machine.

## Proposed conventions

The owner stated on 2026-12-12 how the settings serve more than one person: CymenixOS offers broad
settings with neutral defaults, a thin layer above it states the dotfiles of the owner, and every
machine states only what its hardware decides, such as its monitors, so nobody who uses CymenixOS
receives the key bindings of the owner and no adapter is written anew for a machine.

1. A value every adapter of a port needs, such as a chord, a duration or a choice of a program, is a
   setting of the port; a value only one program knows, such as a plugin list of OBS, is a setting
   of the adapter below `adapters.<adapter>`.
2. Every default is neutral, the default of the program itself or nothing, never a choice of the
   owner. The value an adapter fixes today moves into the layer of the owner, or into the machine
   where the hardware decides it, such as `BAT0`, the sensor of the temperature or the monitors, so
   the machines of the owner retain their behaviour through that layer.
3. A duration is the structure `duration` of `cymenixos.process.structures`, `{milliseconds;}`, so
   no setting names a unit in its name.
4. A chord a role contributes to the desktop, such as the chords of OBS, voxtype, grim, hyprpicker
   and the panel, is a setting `chords` of that role, a structure of nouns for its actions, each
   the existing `desktop chord`, so the declaration of a person moves a chord and the collision
   check of the desktop refuses two equal ones.
5. The actions of the compositor itself, focus, movement, workspaces and the modifier, become the
   setting `chords` of the port `desktop`, which every compositor renders.
6. A program a role starts, such as the mail client of the panel or the terminal of nvtop, comes
   from the port that names that program, never from a name an adapter fixes.
7. A setting that is flat today, such as `host_key_store`, `sealing_index`, `payload_name`,
   `cipher_modules`, `discard_requests` or `timeout_milliseconds`, is nested by the same move.

## Order of the work

The work goes port by port, each with its tests and the gate, in this order: the chords of the
desktop and its roles; the idle stages, the lock screen and the notifications; the firewall, the
shells over SSH and the VPN; the browsers, the editors and the mail transport; the init, the
logging and the storage; the rest.


## Inventory of hardwired behaviour in src/adapter/flavors/session

Scope: every port and adapter below `src/adapter/flavors/session`, with their `foreign_code`.
Every path below is relative to `src/adapter/flavors/session`. Line numbers are those of the
file today (working tree of 2026-12-12).

Notation of a proposed setting:

- `P port.path: key.sub` is a setting of the PORT, shared by every adapter of that port, stated
  at `flavors.(flavor).session.<port path>.key.sub`.
- `A adapter: key.sub` is a setting of the ADAPTER, stated at
  `flavors.(flavor).session.<port path>.adapters.<adapter>.key.sub`.
- A chord is the existing structure `desktop chord` `{modifiers; key;}` of the desktop port;
  a "binding" is the existing `desktop key binding` `{chord; command; repetition; validity;}`.
- "default" is the value that retains today's behaviour.

Excluded: store paths, internal script structure, values that are settings already
(`desktop.key_bindings`, `desktop.start_commands`, `desktop.lid.display`, `desktop.wallpapers`,
`hyprland.monitors`, `hyprland.window_rules`, `hyprland.package`, `obs.encoders`,
`obs.websocket.password_file`, `obs.package`, `hyprlock.avatar`, `idle.timeout.seconds`,
`quickshell.configuration.{name,directory,notification_service,widgets}`, `login.terminals`,
`login.actions.{lid_switch,power_key}`, `audio.clock.{rate,quantum,allowed_rates}`,
`audio.outputs`, `zsh.{aliases,plugins,history.size,variables,initialization,package}`,
`herdr.{package,machines}`, `seatd.package`, `pipewire.compatibility`).

Count: 192 items (rows 1-175, 17 shell rows 176-176p, 4 audio rows A1-A4, less the 4 rows 48, 49, 101 and 113 that only note plumbing or overlap).

---

### 1. desktop (port `desktop`, adapter `hyprland`)

#### 1.1 Chords of the compositor itself (desktop/hyprland/foreign_code/hyprland.lua)

The window manager's own actions are dispatches, not commands, so `key_bindings` cannot express
them. They belong on the PORT: every compositor has a modifier, closes, focuses, moves and
resizes windows, and switches workspaces. Proposal: a structure `P desktop: chords` with nested
nouns per concept; Hyprland renders each.

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 1 | hyprland.lua:53 | main modifier `SUPER` for every compositor chord | P | `P desktop: chords.modifier` | `"SUPER"` |
| 2 | hyprland.lua:78 | fullscreen `SUPER+F` | P | `P desktop: chords.window.fullscreen` | `{modifiers=["SUPER"]; key="F";}` |
| 3 | hyprland.lua:79 | close window `SUPER+Q` | P | `P desktop: chords.window.closure` | `SUPER+Q` |
| 4 | hyprland.lua:83 | floating toggle `SUPER+SHIFT+F` | P | `P desktop: chords.window.floating` | `SUPER+SHIFT+F` |
| 5 | hyprland.lua:86 | swap with master `SUPER+SPACE` | P | `P desktop: chords.window.promotion` | `SUPER+SPACE` |
| 6 | hyprland.lua:80 | reload configuration `SUPER+C` (`hyprctl reload`) | P | `P desktop: chords.session.reload` | `SUPER+C` |
| 7 | hyprland.lua:82 | exit compositor `SUPER+SHIFT+C` | P | `P desktop: chords.session.exit` | `SUPER+SHIFT+C` |
| 8 | hyprland.lua:81 | browser `SUPER+W` runs `$BROWSER` (fixed chord, fixed role) | P | `P desktop: chords.applications.browser` (command from the associations port, not `$BROWSER`) | `SUPER+W`, command `$BROWSER` |
| 9 | hyprland.lua:84 | random wallpaper `SUPER+SHIFT+W` | P | `P desktop: chords.wallpaper` | `SUPER+SHIFT+W` |
| 10 | hyprland.lua:73-75,85 | passthrough submap enter and leave `SUPER+SHIFT+Q` | P | `P desktop: chords.passthrough` | `SUPER+SHIFT+Q` |
| 11 | hyprland.lua:89-94 | workspaces 1..10 on `SUPER+1..0`, move on `SUPER+SHIFT+1..0`; count 10 fixed | P | `P desktop: workspaces.count`; `P desktop: chords.workspace.{focus,movement}` (modifier lists, keys = digits) | `10`; `["SUPER"]`, `["SUPER","SHIFT"]` |
| 12 | hyprland.lua:95-98 | neighbour workspace `SUPER+LEFT/RIGHT` (repeating), move `SUPER+SHIFT+LEFT/RIGHT` | P | `P desktop: chords.workspace.neighbours.{focus,movement}.{previous,next}` | as today |
| 13 | hyprland.lua:99-100 | wheel over workspace with `SUPER+mouse_down/up` | P | `P desktop: chords.workspace.neighbours.wheel` (modifier list) | `["SUPER"]` |
| 14 | hyprland.lua:103-106 | focus direction on vim keys `SUPER+H/J/K/L` | P | `P desktop: chords.focus.{left,right,up,down}` | `SUPER+H/L/K/J` |
| 15 | hyprland.lua:109-112 | move window `SUPER+ALT+H/J/K/L` | P | `P desktop: chords.window.movement.{left,right,up,down}` | `SUPER+ALT+H/L/K/J` |
| 16 | hyprland.lua:115-118 | resize `SUPER+SHIFT+H/J/K/L` | P | `P desktop: chords.window.resizing.{left,right,up,down}` | `SUPER+SHIFT+H/L/K/J` |
| 17 | hyprland.lua:115-118 | resize step 10 px | P | `P desktop: window.resizing.step` | `10` |
| 18 | hyprland.lua:121-122 | drag and resize with `ALT+mouse:272/273` | P | `P desktop: chords.pointer.{dragging,resizing}` | `ALT+mouse:272`, `ALT+mouse:273` |
| 19 | hyprland.lua:125-131 | scratch workspace `magic` on `SUPER+grave` | P | `P desktop: scratchpad = {name; chord;}` (option, null disables) | `{name="magic"; chord=SUPER+grave;}` |
| 20 | hyprland.lua:97-98,103-118 | repetition flag fixed per bind | P | part of each chord entry: reuse `repetition` of `desktop key binding` | as today |

#### 1.2 Layout, decoration, input, behaviour (hyprland.lua and colors.lua)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 21 | hyprland.lua:26 | layout `master` | P | `P desktop: layout.arrangement` enumeration `master_arrangement`/`dwindle_arrangement` | `"master_arrangement"` |
| 22 | hyprland.lua:24 | inner gaps 6 | P | `P desktop: layout.gaps.inner` | `6` |
| 23 | hyprland.lua:25 | outer gaps 12 | P | `P desktop: layout.gaps.outer` | `12` |
| 24 | hyprland.lua:23 | border size 2 | P | `P desktop: decoration.border.size` | `2` |
| 25 | hyprland.lua:17 | corner rounding 4 | P | `P desktop: decoration.rounding` | `4` |
| 26 | colors.lua:12 | active border gradient accent to highlight, angle 45 | A | `A hyprland: decoration.border.gradient.angle` | `45` |
| 27 | hyprland.lua:6-16 | blur enabled, passes 2, size 4, noise 0.02, contrast 0.9, brightness 0.9, vibrancy 0.2, vibrancy darkness 0.1, special false | A | `A hyprland: decoration.blur = {presence; passes; size; noise; contrast; brightness; vibrancy = {level; darkness;}; special_workspaces;}` | as today |
| 28 | hyprland.lua (absent) | no `animations` section: Hyprland defaults are implied | A | `A hyprland: animations = {presence; curves; entries;}` | Hyprland defaults |
| 29 | hyprland.lua:3 | `allow_workspace_cycles = true` | A | `A hyprland: workspaces.cycling` enumeration | `"cycle_permission"` |
| 30 | hyprland.lua:29 | `follow_mouse = 0`: focus never follows the pointer | P | `P desktop: focus.pointer` enumeration `pointer_independence`/`pointer_following` | `"pointer_independence"` |
| 31 | hyprland.lua:33 | pointer `sensitivity = 0` | P (input) | belongs on the port `input.pointer` as `sensitivity`; hyprland reads it like `acceleration` | `0` |
| 32 | hyprland.lua:40 | window swallowing on | A | `A hyprland: window.swallowing` enumeration | `"swallowing_presence"` |
| 33 | hyprland.lua:38-39 | logo and splash off | A | `A hyprland: branding = {logo; splash;}` | both absent |
| 34 | hyprland.lua:20 | `no_update_news = true` | A | `A hyprland: ecosystem.news` | `"news_absence"` |
| 35 | hyprland.lua:50 | key press and pointer motion wake the display | P | `P desktop: display.wake = {keys; pointer;}` | both on |
| 36 | hyprland.lua:62 | catch-all monitor `highrr`, `auto`, scale 1 | A | `A hyprland: monitor_fallback = {mode; position; scale;}` | `{mode="highrr"; position="auto"; scale="1";}` |
| 37 | default.nix:209-214 | HDR render block `direct_scanout=0`, `cm_auto_hdr=0`, `keep_unmodified_copy=1`, `cm_sdr_eotf="gamma22force"` whenever one monitor has a high range | A | `A hyprland: high_range_rendering = {direct_scanout; automatic_range; unmodified_copy; standard_transfer;}` | as today |

#### 1.3 Wallpaper, lid, programs (desktop/hyprland/default.nix)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 38 | default.nix:132 | wallpaper rotation every 3600 s | P | `P desktop: wallpaper.rotation.interval` (seconds, null disables rotation) | `3600` |
| 39 | default.nix:353-356 | wallpaper daemon `awww` and the rotation always start | P | `P desktop: wallpaper.rotation.presence` (or a port `desktop.wallpaper` of its own with adapter `awww`) | on |
| 40 | default.nix:84-95 | accepted image extensions list (bmp..webp) | A | `A hyprland: wallpaper.extensions` | the 10 extensions |
| 41 | default.nix:100-108 | wait for the daemon: 100 tries x 0.1 s | A | `A hyprland: wallpaper.daemon.patience` (seconds) | `10` |
| 42 | default.nix:116 | wallpaper link name `random` inside the wallpaper directory | A | `A hyprland: wallpaper.link` | `"random"` |
| 43 | default.nix:398-407 | lid open restores the monitor with `mode=preferred`, `position=0x0`, `scale=1`, ignoring the declared `monitors` | P | `P desktop: lid.restoration = {mode; position; scale;}` (or read the matching entry of `hyprland.monitors`) | `{mode="preferred"; position="0x0"; scale="1";}` |
| 44 | default.nix:412-416 | lid close locks when one monitor is present, else disables the panel | P | `P desktop: lid.closure` enumeration `lock_screen`/`display_absence`/`automatic` | `"automatic"` |
| 45 | default.nix:393 | lock fallback without a lock adapter: DPMS off | P | `P desktop: lid.fallback` | `"display_off"` |
| 46 | default.nix:157-166 | lid chords `switch:on/off:Lid Switch` fixed device name | A | `A hyprland: lid.switch` (device name) | `"Lid Switch"` |
| 47 | default.nix:466-474 | always installed: brightnessctl, hyprsunset, awww, wl-clipboard, at-spi2-core | A | `A hyprland: programs` list of derivations | those five |
| 48 | default.nix:349-352 | start commands `awww-daemon` and `wallpaper` precede the stated ones | P | covered by #39 | |
| 49 | hyprland.lua:56-58 | `XDG_SESSION_DESKTOP`/`XDG_CURRENT_DESKTOP` = `Hyprland` | plumbing | excluded | |

### 2. desktop.capture.screenshots (port, adapter `grim`)

The port has no settings at all.

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 50 | capture/screenshots/grim/default.nix:47-54 | area screenshot on `SUPER+S` | P | `P desktop.capture.screenshots: chords.area` | `SUPER+S` |
| 51 | grim/default.nix:55-65 | whole display on `SUPER+SHIFT+D` | P | `P desktop.capture.screenshots: chords.display` | `SUPER+SHIFT+D` |
| 52 | grim/default.nix:30,44 | file name `$(date +%s).png` | P | `P desktop.capture.screenshots: file = {name; format;}` (name a strftime pattern, format enumeration png/jpeg) | `{name="%s"; format="png";}` |
| 53 | grim/default.nix:31-32 | area capture goes to the clipboard, display capture does not | P | `P desktop.capture.screenshots: clipboard = {area; display;}` | `{area=true; display=false;}` as enumerations |
| 54 | grim/default.nix:31 | area image shaved by 1x1 px (`convert -shave 1x1`) | A | `A grim: shave` (pixels, 0 disables) | `1` |
| 55 | grim/default.nix (absent) | no notification after a capture | P | `P desktop.capture.screenshots: notification` | absent |
| 56 | grim/default.nix:31 | selection tool `slurp` fixed | A | `A grim: selection.package` | `packages.slurp` |
| 57 | grim/default.nix | `grim` package fixed | A | `A grim: package` | `packages.grim` |

### 3. desktop.capture.colors (port, adapter `hyprpicker`)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 58 | capture/colors/hyprpicker/default.nix:11-19 | picker on `SUPER+U` | P | `P desktop.capture.colors: chord` | `SUPER+U` |
| 59 | hyprpicker/default.nix:17 | bare `hyprpicker`: output format hex, no `--autocopy` | P | `P desktop.capture.colors: format` enumeration hex/rgb/hsl/hsv/cmyk; `P desktop.capture.colors: clipboard` | `"hex"`; clipboard absent |
| 60 | hyprpicker/default.nix | package fixed | A | `A hyprpicker: package` | `packages.hyprpicker` |

### 4. desktop.capture.recording (port, adapter `obs`)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 61 | recording/obs/default.nix:209 | studio toggle `SUPER+O` | P | `P desktop.capture.recording: chords.application` | `SUPER+O` |
| 62 | obs/default.nix:204-207,210 | recording toggle `SUPER+CTRL+O` (`control_binding` modifiers fixed) | P | `P desktop.capture.recording: chords.recording` | `SUPER+CTRL+O` |
| 63 | obs/default.nix:211 | streaming toggle `SUPER+CTRL+T` | P | `P desktop.capture.recording: chords.streaming` | `SUPER+CTRL+T` |
| 64 | obs/default.nix:212 | replay buffer toggle `SUPER+CTRL+B` | P | `P desktop.capture.recording: chords.replay.buffer` | `SUPER+CTRL+B` |
| 65 | obs/default.nix:213 | replay save `SUPER+CTRL+S` | P | `P desktop.capture.recording: chords.replay.preservation` | `SUPER+CTRL+S` |
| 66 | obs/default.nix:214 | virtual camera toggle `SUPER+CTRL+V` | P | `P desktop.capture.recording: chords.camera` | `SUPER+CTRL+V` |
| 67 | obs/foreign_code/basic.ini:71-79 | OBS internal hotkeys duplicate the same chords as OBS key codes, retained apart from #61-66 | A | render from the chords of #62-66, no setting of its own | derived |
| 68 | obs/foreign_code/basic.ini:5-12 | 60 fps, base and output 1920x1080 | P | `P desktop.capture.recording: video = {rate; resolution = {base = {width; height;}; output = {width; height;};};}` | `60`, `1920x1080` both |
| 69 | basic.ini:13-19 | NV12, 10 bit, Rec. 709, full range, SDR white 300, HDR peak 1000, bicubic scaling | A | `A obs: video.color = {format; depth; space; range; levels = {standard_white; high_range_peak;};}`; `A obs: video.scaling` | as today |
| 70 | basic.ini:31,59 | container `mkv` | P | `P desktop.capture.recording: file.container` | `"mkv"` |
| 71 | basic.ini:23 | file name pattern `%CCYY-%MM-%DD_%hh-%mm-%ss` | P | `P desktop.capture.recording: file.name` | as today |
| 72 | basic.ini:54-56,63-64 | replay buffer on, 30 s, 512 MB | P | `P desktop.capture.recording: replay = {duration; size;}` | `{duration=30; size=512;}` |
| 73 | basic.ini:34,37,61 | audio encoder `ffmpeg_aac` | A | `A obs: encoders.audio` | `"ffmpeg_aac"` |
| 74 | basic.ini:35,42-53 | 1 recorded track; 6 tracks at 320 kbit/s named Desktop, Mic, Browser, Game, AUX 1, AUX 2 | A | `A obs: audio.tracks` list of `{name; bitrate;}`; `A obs: audio.recording.tracks` | as today |
| 75 | basic.ini:67-68 | 48000 Hz stereo | A | `A obs: audio.{rate,channels}` (rate could follow `audio.clock.rate`) | `48000`, `"stereo"` |
| 76 | basic.ini:25-28 | stream reconnect, 2 s delay, 25 retries, IPv4+IPv6 | A | `A obs: streaming.reconnection = {delay; attempts;}`; `A obs: streaming.address_family` | as today |
| 77 | obs/default.nix:111-119 | file encoder: CQP 20, preset p4, multipass fullres, lookahead, adaptive quantization, 0 B-frames | A | `A obs: encoders.file_parameters = {rate_control; quality; preset; multipass; lookahead; adaptive_quantization; bidirectional_frames;}` | as today |
| 78 | obs/default.nix:120-123 | stream encoder: CBR 6000 kbit/s | A | `A obs: encoders.stream_parameters = {rate_control; bitrate;}` | `{rate_control="CBR"; bitrate=6000;}` |
| 79 | obs/default.nix:58-98 | fixed list of 40 OBS plugins | A | `A obs: plugins` list of derivations | the 40 plugins |
| 80 | obs/default.nix:228 | default package built with `cudaSupport = true` | A | already `package`; split as `A obs: acceleration` enumeration cuda/none | cuda |
| 81 | obs/default.nix:229-236,252 | gstreamer plugin set and `nv-codec-headers-12` always installed | A | `A obs: codecs` list of derivations | as today |
| 82 | obs/default.nix:128 | websocket port 4455 | A | `A obs: websocket.port` | `4455` |
| 83 | obs/default.nix:126 | websocket alerts off | A | `A obs: websocket.alerts` | absent |
| 84 | obs/foreign_code/programs/obs-launch.sh:1 | launch always starts the replay buffer and recording, minimized to tray, profile `Default` | P | `P desktop.capture.recording: start = {recording; replay;}`; `A obs: tray` | both on; tray on |
| 85 | obs-ensure-closed.sh:12, obs-toggle.sh:11, stop-obs.sh:6 | 30 s patience for recording end and process exit | A | `A obs: patience` (seconds) | `30` |
| 86 | obs/default.nix:259-262 | persistence of `.config/obs-studio` and `.local/share/flatpak/db` | A | `A obs: persistence.directories` | as today |
| 87 | obs/default.nix:110 | profile name `Default` | A | `A obs: profile` | `"Default"` |

### 5. desktop.lock.screen (port, adapter `hyprlock`)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 88 | lock/screen/default.nix:19-22 | no font dependency: hyprlock never states a font family | P | add dependency `fonts.text`; hyprlock renders `font_family` from it | system default |
| 89 | hyprlock.conf:3 | grace 0 s | P | `P desktop.lock.screen: grace` (seconds) | `0` |
| 90 | hyprlock.conf:4 | cursor hidden | P | `P desktop.lock.screen: cursor` enumeration | `"cursor_absence"` |
| 91 | hyprlock.conf:2 | loading bar off | A | `A hyprlock: loading_bar` | absent |
| 92 | lock.sh:4-10 | background: random image of the wallpaper directory, else colour | P | `P desktop.lock.screen: background` enumeration `random_wallpaper`/`palette_color`, plus option `image` | `"random_wallpaper"` |
| 93 | hyprlock.conf:8 | background blur passes 0 | A | `A hyprlock: background.blur.passes` | `0` |
| 94 | hyprlock.conf:24-32 | clock label `$TIME`, size 90, top right | P | `P desktop.lock.screen: clock = {presence; size;}` | `{presence; size=90;}` |
| 95 | hyprlock.conf:36 | date label `%A, %d %B %Y`, size 25, refresh 12 h | P | `P desktop.lock.screen: date = {format; size;}` | `{format="%A, %d %B %Y"; size=25;}` |
| 96 | hyprlock.conf:14-22 | keyboard layout label, size 25, top left | P | `P desktop.lock.screen: keyboard_layout = {presence; size;}` | on, `25` |
| 97 | hyprlock.conf:44-63 | input field 300x60, outline 4, dots 0.2/0.2 | A | `A hyprlock: input_field = {size = {width; height;}; outline; dots = {size; spacing;};}` | as today |
| 98 | hyprlock.conf:55 | placeholder text `Logged in as $USER` | P | `P desktop.lock.screen: placeholder` | `"󰌾 Logged in as $USER"` |
| 99 | hyprlock/default.nix:45 | avatar size 100 | A | `A hyprlock: avatar` becomes `{path; size;}` | `{path=null; size=100;}` |
| 100 | hyprlock/default.nix:31-38 | fallback palette without theme (black, white, `8aadf4` ...) | P | fallback belongs to the appearance theme port, not the adapter | as today |
| 101 | lock.sh:1-3 | second lock is a no-op | plumbing | excluded | |

### 6. desktop.lock.idle (port, adapter `hypridle`)

All stages are derived from one `timeout.seconds` (default 3000). Proposal: the PORT states
the stages, each with its own delay, so a person can declare dim/lock/off/suspend apart.

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 102 | hypridle/default.nix:85 | dimming warning at `timeout/2 - 30` | P | `P desktop.lock.idle: stages.dimming.warning` (seconds, null none) | `1470` |
| 103 | hypridle/default.nix:86 | dimming at `timeout/2 - 10` | P | `P desktop.lock.idle: stages.dimming.delay` | `1490` |
| 104 | hypridle.conf:15 | dimming by `10%-` | P | `P desktop.lock.idle: stages.dimming.reduction` (percent) | `10` |
| 105 | hypridle/default.nix:87 | lock warning at `timeout - 30` | P | `P desktop.lock.idle: stages.lock.warning` | `2970` |
| 106 | hypridle/default.nix:88 | lock at `timeout` | P | `P desktop.lock.idle: stages.lock.delay` (replaces `timeout.seconds`) | `3000` |
| 107 | hypridle/default.nix:89 | display off at `timeout + 30` | P | `P desktop.lock.idle: stages.display.delay` | `3030` |
| 108 | hypridle/default.nix:91 | suspension at `timeout * 2` | P | `P desktop.lock.idle: stages.suspension.delay` (null none) | `6000` |
| 109 | hypridle/default.nix:28-39 | suspension skipped while any media player plays | P | `P desktop.lock.idle: stages.suspension.media_exception` | on |
| 110 | hypridle.conf:9,20 | warning texts `Idle! dimming colors soon...`, `Locking session soon...` | P | `P desktop.lock.idle: stages.{dimming,lock}.message` | as today |
| 111 | hypridle.conf:3-4 | D-Bus and systemd inhibitors respected | A | `A hypridle: inhibitors` enumeration | `"inhibitor_respect"` |
| 112 | hypridle.conf:2 | lock before sleep | P | `P desktop.lock.idle: sleep_lock` | on |
| 113 | hypridle/default.nix:54 | minimum timeout 62 s follows the derivation | | disappears with #102-108 | |

### 7. desktop.notifications (port, adapter `swaync`)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 114 | swaync/foreign_code/config.json:2-3 | position right/top | P | `P desktop.notifications: position = {horizontal; vertical;}` | `{horizontal="right"; vertical="top";}` |
| 115 | config.json:12-14 | expiry 10 s normal, 5 s low, 0 (never) critical | P | `P desktop.notifications: expiry = {normal; low; critical;}` | `{normal=10; low=5; critical=0;}` |
| 116 | config.json:18 | notification width 500 | P | `P desktop.notifications: popup.width` | `500` |
| 117 | config.json:9-11 | icon 64, body image 200x100 | A | `A swaync: images = {icon; body = {width; height;};}` | as today |
| 118 | config.json:16-17 | control centre 500x900, margins 10 | A | `A swaync: center = {size = {width; height;}; margin;}` | as today |
| 119 | config.json:25-30 | widgets `title`, `mpris`, `dnd`, `notifications` | A | `A swaync: center.widgets` | as today |
| 120 | config.json:21 | transition 200 ms | P | `P desktop.notifications: transition` (ms) | `200` |
| 121 | config.json:33-38 | titles `Notification Center`, `Do Not Disturb`, button `Clear All` | A | `A swaync: center.titles` | as today |
| 122 | config.json:19,22-24 | keyboard shortcuts on, hide on clear/action off, script failure notify on | A | `A swaync: behaviour = {...}` | as today |
| 123 | swaync/foreign_code/colors.css:1-17 | fallback palette without theme (Tokyo Night) | P | fallback from the theme port | as today |
| 124 | style.css:31,99,151 | radius 5 px, border 2 px | P | `P desktop.notifications: decoration = {rounding; border;}` (or read `desktop.decoration`) | `{rounding=5; border=2;}` |
| 125 | swaync/default.nix | no chord to open the centre (quickshell has one, swaync none) | P | `P desktop.notifications: chords.center` | null |

### 8. desktop.panel (port, adapter `quickshell`)

#### 8.1 Chords (panel/quickshell/default.nix)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 126 | quickshell/default.nix:249 | launcher `SUPER+D` | P | `P desktop.panel: chords.launcher` | `SUPER+D` |
| 127 | quickshell/default.nix:250 | power menu `SUPER+BACKSPACE` | P | `P desktop.panel: chords.power_menu` | `SUPER+BACKSPACE` |
| 128 | quickshell/default.nix:251 | notification centre `SUPER+N` | P | `P desktop.panel: chords.notification_center` | `SUPER+N` |
| 129 | quickshell/default.nix:252 | emoji picker `SUPER+SEMICOLON` | P | `P desktop.panel: chords.emoji_picker` | `SUPER+SEMICOLON` |
| 130 | quickshell/default.nix:128-134,253-256 | night light `SUPER+ALT+UP/DOWN/LEFT/RIGHT` brighter/darker/warmer/cooler | P | `P desktop.panel: night_light.chords.{brightness = {increase; decrease;}; temperature = {warmth; coolness;};}` | as today |
| 131 | quickshell/default.nix:257 | warm toggle `SUPER+ALT+N` | P | `P desktop.panel: night_light.chords.warmth_switch` | `SUPER+ALT+N` |
| 132 | quickshell/default.nix:258 | display off `SUPER+ALT+D` | P | `P desktop.panel: night_light.chords.display` | `SUPER+ALT+D` |
| 133 | quickshell/default.nix:244-247 | reset `SUPER+ALT+BACKSPACE` | P | `P desktop.panel: night_light.chords.reset` | `SUPER+ALT+BACKSPACE` |
| 134 | quickshell/default.nix:73-77 | suspend and hibernate lock first, then wait 1 s | P | `P desktop.panel: power_menu.lock` = `{presence; delay;}` | `{presence; delay=1;}` |

#### 8.2 Night light behaviour (foreign_code/cymenix/NightLight.qml)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 135 | NightLight.qml:23-24 | temperature range 2500..6500 K | P | `P desktop.panel: night_light.temperature.{minimum,maximum}` | `2500`, `6500` |
| 136 | NightLight.qml:32 | warm temperature 3400 K | P | `P desktop.panel: night_light.temperature.initial` | `3400` |
| 137 | NightLight.qml:28 | temperature step 250 K | P | `P desktop.panel: night_light.temperature.step` | `250` |
| 138 | NightLight.qml:27 | brightness step 5 % | P | `P desktop.panel: night_light.brightness.step` | `5` |
| 139 | NightLight.qml:61 | display off after 1.5 s | A | `A quickshell: configuration.night_light.display_delay` | `1.5` |
| 140 | NightLight.qml (and hyprland default.nix:469) | backend fixed to hyprsunset over hyprctl | P | night light deserves a port of its own (`desktop.night_light`, adapter `hyprsunset`) instead of living in the panel | hyprsunset |

#### 8.3 Fixed programs inside the panel (TopBar.qml, BottomBar.qml, ...)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 141 | TopBar.qml:145 | mail pill click opens `thunderbird` | P | dependency on `applications.mail.clients` (default client) or `P desktop.panel: mail.client` command | `thunderbird` |
| 142 | TopBar.qml:226 | GPU pill click runs `kitty -1 --title=kitty nvtop` | P | terminal from `applications.terminal` (associations), monitor from `applications.monitoring`; `P desktop.panel: graphics_load.command` | as today |
| 143 | BottomBar.qml:625,672 | volume and microphone right click runs `pavucontrol` | P | dependency on the audio port for a mixer command, or `P desktop.panel: audio.mixer` | `pavucontrol` |
| 144 | NotificationCenter.qml:327, NotificationPopups.qml:217 | links open with `xdg-open` | A | `A quickshell: configuration.link_opener` (or from associations) | `xdg-open` |
| 145 | BottomBar.qml:222-235 | voxtype status pill always present, command `voxtype status --follow` | P | `P desktop.panel: widgets.dictation` (and a dependency on `applications.dictation` instead of the command name) | on |
| 146 | BottomBar.qml:240-243 | keyboard switch via `wootswitch` | A | `A quickshell: configuration.widgets.keyboard_switch` becomes `{presence; package;}` | `wootswitch` |
| 147 | TopBar.qml:224 | GPU stats via `qs-nvidia` (NVIDIA only) | A | `A quickshell: configuration.widgets.graphics_load` becomes `{presence; command;}` | `qs-nvidia` |
| 148 | Keylight.qml:48-134 | key lights through command `keylight` | A | `A quickshell: configuration.widgets.key_lights` becomes `{presence; command;}` | `keylight` |
| 149 | Rgb.qml:29,52,79 | RGB through `rgb-toggle`, `rgb-brightness`, `rgb-status` | A | `A quickshell: configuration.widgets.lighting` becomes `{presence; commands;}` | as today |
| 150 | Rgb.qml:18 | RGB brightness step 25 % | A | `A quickshell: configuration.widgets.lighting.step` | `25` |
| 151 | Brightness.qml:58,66 | backlight class `backlight`, middle-click to 50 % | A | `A quickshell: configuration.backlight = {class; reset;}` | `{class="backlight"; reset=50;}` |
| 152 | TopBar.qml:311 | battery path `/sys/class/power_supply/BAT0` | A | `A quickshell: configuration.battery.device` | `"BAT0"` |
| 153 | TopBar.qml:340-341, 320-325 | battery warning 30 %, critical 15 % | P | `P desktop.panel: battery.levels = {warning; critical;}` | `{warning=30; critical=15;}` |
| 154 | SysStats.qml:251-258 | CPU temperature sensor `pci0000:00/0000:00:18.3` (AMD k10temp) first | A | `A quickshell: configuration.sensors.temperature` list of paths | as today |
| 155 | TopBar.qml:186 | temperature critical at 80 C | P | `P desktop.panel: temperature.critical` | `80` |
| 156 | BottomBar.qml:697,713 | clock `HH:mm`, date `dddd, dd MMMM yyyy` | P | `P desktop.panel: clock = {format; date;}` | as today |
| 157 | mail_count/foreign_code/qs-mail.sh:5 | only `INBOX/new` counts as unread | P | `P desktop.panel: mail.folders` | `["INBOX"]` |
| 158 | BottomBar.qml:161 | taskbar hides app id `explorer.exe` | P | `P desktop.panel: taskbar.exclusions` | `["explorer.exe"]` |
| 159 | BottomBar.qml:119 | launcher icon `nix-snowflake` | A | `A quickshell: configuration.launcher.icon` | `"nix-snowflake"` |
| 160 | shell.qml:29-49 | top bar and bottom bar on every screen; module order fixed in TopBar/BottomBar | P | `P desktop.panel: bars = {top = {modules; screens;}; bottom = {...};}` | as today |

#### 8.4 Intervals, sizes, colours (Theme.qml, Notifs.qml, pollers)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 161 | TopBar.qml:132; SysStats.qml:122,139; TopBar.qml:301; Brightness.qml:50; Rgb.qml:87; Keylight.qml:146; NightLight.qml:152; BottomBar.qml:241,705; TopBar.qml:225 | polling: mail 5 s, stats 1 s, disk/sensors 30 s, battery 10 s, brightness 2 s, RGB 5 s, key lights 5 s, night light 5 s, keyboard switch 1 s, clock 5 s, GPU 5 s | A | `A quickshell: configuration.intervals = {mail; statistics = {fast; slow;}; battery; backlight; lighting; key_lights; night_light; keyboard_switch; clock; graphics_load;}` (ms) | as today |
| 162 | Theme.qml:16-22 | bar height 60, margin 12, pill height 44, radius 12, inner radius 8, spacing 4, padding 14 | P/A | `P desktop.panel: bar = {height; margin;}`; `A quickshell: configuration.geometry = {pill = {height; radius; spacing; padding;}; inner_radius;}` | as today |
| 163 | Theme.qml:27 | fade 300 ms; TrayMenu.qml:168-177 slide 150 ms | A | `A quickshell: configuration.animation = {fade; slide;}` | `300`, `150` |
| 164 | Notifs.qml:30 | at most 5 toasts | P | `P desktop.notifications`-like setting on the panel: `P desktop.panel: notifications.popup.limit` | `5` |
| 165 | Notifs.qml:44 | toast expiry 5 s when the app asks for none; critical never | P | `P desktop.panel: notifications.expiry = {normal; critical;}` (same structure as #115) | `{normal=5; critical=0;}` |
| 166 | Notifs.qml:57 | hover contains a toast 1.5 s | A | `A quickshell: configuration.notifications.retain` | `1500` |
| 167 | NotificationPopups.qml:13-14,32-33 | toasts top right, margins 8/12 | P | `P desktop.panel: notifications.position` (same structure as #114) | top right |
| 168 | PowerMenu.qml:9-10; EmojiPicker.qml:17-19 | card sizes 360x380 and 560x520, emoji cell 52 | A | `A quickshell: configuration.cards = {power_menu; emoji_picker = {size; cell;};}` | as today |
| 169 | EmojiPicker.qml:67 | typing delay 120 ms before `wtype` | A | `A quickshell: configuration.emoji_picker.delay` | `120` |
| 170 | TopBar.qml:364 | power icon colour `white`, not from the palette | P | read `palette.foreground` (appearance), no new setting | |
| 171 | default_look.json:1-20 | fallback palette and font `monospace` 16 without theme | P | fallback belongs to the appearance ports | as today |

Defect found on the way, not a setting: BottomBar.qml:253 tells the person to press
`Mod+Shift+Escape` to leave a submap, but hyprland.lua:74 binds `SUPER+SHIFT+Q`. With #10 the
tooltip can name the declared chord. TopBar.qml:358 likewise names `SUPER+Backspace`, which
#127 would make declarable.

### 9. desktop.authentication (port, adapter `polkit_kde_agent`)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 172 | authentication/polkit_kde_agent/default.nix:3,11 | package `kdePackages.polkit-kde-agent-1` | A | `A polkit_kde_agent: package` | as today |

### 10. login, seat (ports `login`, `seat`; adapters `elogind`, `agetty`, `seatd`)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 173 | login/default.nix:46-49; elogind/default.nix:100-105 | only lid and power key are declarable; suspend key, hibernate key, reboot key, idle action, `KillUserProcesses` are elogind defaults | P | `P login: actions.keys = {power; suspension; hibernation; reboot;}` (move `power_key` into it); `P login: actions.idle = {action; delay;}` | elogind defaults |
| 174 | elogind/default.nix:4-5 | package fixed | A | `A elogind: package` | `packages.elogind` |
| 175 | seatd/default.nix:38-43 | log level `info` | A | `A seatd: log.level` | `"info"` |

### 11. shell (port `shell`, adapters `zsh`, `starship`, `fzf`, `zoxide`, `direnv`, `herdr`)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| 176 | zsh/foreign_code/zshrc:38-62 | vi key map, menu hjkl, cursor shapes, `^e` edit command line | P | `P shell: line_editor = {keymap; chords.editor;}` | `{keymap="vi_keymap"; ...}` |
| 176a | zshrc:26-30 | history options (share, ignore dups/space, no append...) | P | `P shell: history = {sharing; duplicates; size;}` (move `zsh.history.size` up) | as today |
| 176b | zshrc:20 | history file `.local/share/zsh/zsh_history` | A | `A zsh: history.file` | as today |
| 176c | zshrc:9 | autosuggestion strategy `history`; always loaded | A | `A zsh: suggestions = {presence; strategy;}` | on, `["history"]` |
| 176d | zshrc:70-75 | syntax highlighting `main`; substring search on Up/Down always loaded | A | `A zsh: highlighting.highlighters`; `A zsh: history_search = {presence; chords;}` | as today |
| 176e | zsh/default.nix:16-18; zshenv:3 | oh-my-zsh always the framework | A | `A zsh: framework` (option of derivation) | `oh-my-zsh` |
| 176f | zsh/foreign_code/zprofile:1-8 | `LESS` and its termcap colours fixed, not from the theme | A | render from the palette, or `A zsh: pager.colors` | as today |
| 176g | starship/foreign_code/starship.toml:1-54 | whole prompt: no newline, command timeout 500, scan timeout 10000, truncation 6, git symbols, username always, nix_shell off | A | `A starship: configuration` (attribute set merged over the foreign file) plus `A starship: timeouts = {command; scan;}` | as today |
| 176h | starship/default.nix:4 | package fixed | A | `A starship: package` | `packages.starship` |
| 176i | fzf/default.nix:15; initialization.zsh:2-3 | key bindings and completion always sourced; options only colours | A | `A fzf: {package; key_bindings; completion; options;}` | on, on, `[]` |
| 176j | zoxide/foreign_code/initialization.zsh:1 | command name `z` (no `--cmd`), package fixed | A | `A zoxide: {package; command;}` | `{command="z";}` |
| 176k | direnv/foreign_code/direnv.toml:2-3 | `hide_env_diff = true`, `warn_timeout = 100h`; nix-direnv always | A | `A direnv: {difference_display; warning.timeout; nix_integration;}` | as today |
| 176l | herdr/foreign_code/config.toml:28-63 | whole key map of herdr (prefix and Alt mirrors) | A | `A herdr: keys` (map action to list of chords) | as today |
| 176m | config.toml:7-11 | sidebar collapsed and hidden, close without confirmation, no onboarding, no version check | A | `A herdr: interface = {sidebar; confirmation;}` | as today |
| 176n | herdr/default.nix:30-33 | base theme names `catppuccin` / `catppuccin-latte` | A | `A herdr: theme_names = {dark_mode; light_mode;}` | as today |
| 176o | herdr/foreign_code/closing_initialization.zsh:32-34 | every graphical terminal execs `herdr` at once | P | `P shell.multiplexer: attachment` enumeration `automatic_attachment`/`manual_attachment` | `"automatic_attachment"` |
| 176p | herdr/default.nix:119; closing_initialization.zsh:3-9 | alias `tls`, function `tma` | A | `A herdr: aliases` (`zsh.aliases` can already override `tls`) | as today |

### 12. audio (port `audio`, adapter `pipewire`)

| # | file:line | hardwired value | where | proposed setting | default |
|---|---|---|---|---|---|
| A1 | audio/pipewire/foreign_code/10-clock.conf:5-6 | min quantum 32, max quantum 2048 | P | `P audio: clock.quantum = {preferred; minimum; maximum;}` (today `clock.quantum` is the preferred value) | `{preferred=1024; minimum=32; maximum=2048;}` |
| A2 | pipewire/default.nix:167 | `pavucontrol` always installed as mixer | P | `P audio: mixer` (option of derivation), also read by the panel (#143) | `pavucontrol` |
| A3 | pipewire/default.nix:55 | output switch notification title `Audio`, icon `audio-card` | A | `A pipewire: output_switch.notification` | as today |
| A4 | audio/pipewire (absent) | no chord for `audio-output-switch` | P | `P audio: chords.output_switch` contributed to `desktop` | null |

Total: 192 items.

### Not in scope, seen on the way

- `src/adapter/flavors/applications/dictation/voxtype` binds its own chords (named in the brief);
  it lives under `applications`, not `session`.
- `applications.terminal` exists, but the panel (#142) and Hyprland (#8) do not read it.
- `account_services/runit/*.sh`: `sv -w 10` and sleeps are supervision plumbing, excluded.

## Inventory: hardwired behaviour in flavors.applications

Scope: `src/adapter/flavors/applications/**`, including every `foreign_code` template, plus the two
helpers the browser adapters delegate to (`src/adapter/platform/linux/applications/chromium_family`
and `chromium_arguments`). Read only; nothing was changed.

Conventions of this list.

- Paths below are relative to `src/adapter/flavors/applications` unless they start with `src/`.
- **Setting path** is the key below the node of the port, `flavors.(flavor).applications.<port>`.
  `PORT` means the setting belongs to the port, because every adapter of it would honour it.
  `ADAPTER` means it lives below `adapters.<adapter>` of the node, because it only means something
  to that tool. Every proposal nests by concept, never flat (`docs/STYLE.md`, "Nothing is flat").
- **Default** retains today's behaviour exactly; the hardwired value moves into the default.
- Excluded: store paths, package lists that only satisfy runtime dependencies, internal script
  structure, desktop entry names, media types an application handles, and every value that
  already is a setting (listed per port under "already declared").
- A template value marked "palette" is already filled from `appearance.theme` and is not listed.

**Count.** 282 rows in 25 port sections; about 20 of them are marked plumbing, defect or
for completeness, so roughly 260 are declarable behaviour. By level: 125 PORT
rows and 157 ADAPTER rows (a row marked "PORT and ADAPTER" counts as PORT).

### browsers

Already declared: port `default_browser`, `appearance`; firefox `package`, `profile_name`,
`language_packs`, `extensions`, `native_messaging_hosts`, `bookmarks`; chromium and brave
`package`, `command_line.{arguments,features}`, `extensions`, `dictionaries`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| B1 | browsers/firefox/default.nix:73,204-208,230-233 | default search engine `ddg`, also in private windows | PORT | `search.default_engine` (selection of `search.engines`) | `"ddg"` |
| B2 | browsers/firefox/default.nix:174-217 | custom engines MyNixOS (`mnix`), Nix Packages (`nix`), NixOS Wiki (`nw`, update interval 86400000 ms); Google hidden with alias `@g` | PORT | `search.engines.(engine) = {address; parameters; aliases; icon; visibility;}` | the five engines of today |
| B3 | browsers/firefox/default.nix:111-114 | start page `previous-session`, locked | PORT | `startup.page` enum `previous_session`/`home`/`blank` | `previous_session` |
| B4 | browsers/firefox/default.nix:115-119 | DNS over HTTPS on, resolver `https://adblock.dns.mullvad.net/dns-query`, locked | PORT | `name_resolution.encryption = {presence; resolver.address; lock;}` | on, Mullvad adblock |
| B5 | browsers/firefox/default.nix:79-87 | telemetry, studies, accounts, Pocket, screenshots, profile import, app update all disabled | PORT | `privacy.telemetry`, `privacy.studies`; ADAPTER `firefox.services.{accounts,pocket,screenshots,update}` | all off |
| B6 | browsers/firefox/default.nix:88-94 | tracking protection on with cryptomining, email tracking, fingerprinting, locked | PORT | `privacy.tracking_protection = {presence; categories; lock;}` | on, three categories |
| B7 | browsers/firefox/default.nix:95-110 | new tab page: search only, no top sites, highlights, Pocket, snippets; suggestions off | ADAPTER | `firefox.home_page.sections`, `firefox.suggestions.{web,sponsored}` | today's set |
| B8 | browsers/firefox/default.nix:120-122 | built in password manager off, no primary password, never offers to save logins | PORT | `passwords.manager.presence` (a password port adapter replaces it) | off |
| B9 | browsers/firefox/default.nix:84 | form history off | PORT | `privacy.form_history` | off |
| B10 | browsers/firefox/default.nix:126-127 | menu bar `default-off`, search bar `unified` | ADAPTER | `firefox.layout.{menu_bar,search_bar}` | `default_off`, `unified` |
| B11 | browsers/firefox/default.nix:143 | HTTPS only mode | PORT | `privacy.encryption_requirement` | on |
| B12 | browsers/firefox/default.nix:129,149-157 | network prediction off, prefetch off, DNS prefetch on, punycode shown | ADAPTER | `firefox.network.{prediction,prefetch,name_prefetch,punycode}` | today's values |
| B13 | browsers/firefox/default.nix:151-154 | connection limits 1800, 10 per server, 5 urgent excess, pacing off | ADAPTER | `firefox.network.connections.{limit,server_limit,urgent_excess}` | 1800, 10, 5 |
| B14 | browsers/firefox/default.nix:146-148 | canvas cache 4096 items, 512 MB, skia font cache 20 MB | ADAPTER | `firefox.caches.{canvas.items,canvas.size,font.size}` | 4096, 512, 20 |
| B15 | browsers/firefox/default.nix:131 | accessibility service force disabled | PORT | `accessibility.presence` | off |
| B16 | browsers/firefox/default.nix:142 | automatic translation popup off | ADAPTER | `firefox.translation.offer` | off |
| B17 | browsers/firefox/default.nix:138-139 | Firefox View tab off | ADAPTER | `firefox.layout.view_tab` | off |
| B18 | browsers/firefox/default.nix:140-141 | address bar suggests history and top sites | ADAPTER | `firefox.address_bar.suggestions.{history,top_sites}` | on, on |
| B19 | browsers/firefox/default.nix:72,492 | `userContent.css` is a fixed file (effectively empty) | ADAPTER | `firefox.style.content` (text) | the file of today |
| B20 | browsers/firefox/default.nix:78-160 | the whole policy set is one fixed record; no way to add or override a single policy | ADAPTER | `firefox.policies` (map merged over the defaults) and `firefox.preferences` (map of locked preferences) | `{}` on top of today's |
| B21 | browsers/firefox/default.nix:440 | language packs `normal_installed` | ADAPTER | `firefox.language_packs` entries with `installation` | `normal_installed` |
| B22 | browsers/firefox/default.nix:494 | extensions only linked into the profile, never force installed, pinned or given private window access | ADAPTER | `firefox.extensions.(extension) = {package; installation; private_windows;}` | linked, as today |
| B23 | src/adapter/platform/linux/applications/chromium_family/default.nix:49-59 | nine Chrome Web Store extension ids as default | ADAPTER (exists) | already `extensions`; but the ids belong to one person, so default should be `[]` and the nine move into a configuration | nine ids (owner decides) |
| B24 | src/adapter/platform/linux/applications/chromium_family/default.nix:48 | update address `https://clients2.google.com/service/update2/crx` | ADAPTER | `extension_store.address` | Google address |
| B25 | src/adapter/platform/linux/applications/chromium_family (whole) | no policies at all: telemetry, DoH, search engine, startup page, password manager, HTTPS only are unset for chromium and brave, unlike firefox | PORT | the PORT settings of B1-B11 rendered as `/etc/chromium/policies` resp. Brave policies | same values as firefox |
| B26 | browsers/brave/package/default.nix:242-251 | features `AcceleratedVideoDecodeLinuxGL`, `AcceleratedVideoEncoder` on; `OutdatedBuildDetector`, `UseChromeOSDirectVideoDecoder` off; always unioned in, cannot be removed | ADAPTER | move into the default of `brave.command_line.features` instead of a union | today's four |
| B27 | src/adapter/platform/linux/applications/chromium_arguments/default.nix:13-17 | Wayland: `--enable-wayland-ime`, `WaylandWindowDecorations` always | ADAPTER | `command_line.input_method` and `features` default | on |
| B28 | src/adapter/platform/linux/applications/chromium_family/default.nix:166-167 | dark theme only through `--force-dark-mode` (forces web content dark too) | ADAPTER | `appearance.content` enum `forced`/`preference` | `forced` |

### text.editors

Already declared: port `default_editor`, `appearance` (theme, fonts); neovim `package`,
`configuration_directory`, `configuration_source`; vscode `package`,
`extensions.packages.{marketplace,machine}`, `extensions.neovim.program`,
`extensions.which_key.bindings`; zed `package`, `extensions`, `path_programs`.

Several values below exist in both vscode and zed with the same meaning; those are proposed as
PORT settings so every editor honours one declaration.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| E1 | text/editors/vscode/foreign_code/settings.json:11; zed/foreign_code/settings.json:17 | format on save on | PORT | `editing.formatting.trigger` enum `save`/`manual` | `save` |
| E2 | vscode/foreign_code/settings.json:103-104; zed/foreign_code/settings.json:3 | autosave off (vscode delay 300 ms) | PORT | `editing.saving = {trigger; delay;}` | `manual`, 300 ms |
| E3 | zed/foreign_code/settings.json:157,153-156; vscode/default.nix:180 (vscode-neovim always installed) | vim mode on, smartcase find, yank highlight 500 ms | PORT | `input.mode` enum `vim`/`standard`; ADAPTER `zed.vim.yank_highlight` | `vim`, 500 ms |
| E4 | zed/foreign_code/settings.json:4 | base keymap `VSCode` | ADAPTER | `zed.keymap.base` | `VSCode` |
| E5 | vscode/foreign_code/keybindings.json (whole file, about 40 bindings); zed/foreign_code/keymap.json (whole file) | every key binding (ctrl+e explorer, ctrl+j/k suggestions, space leader bindings, ctrl-h/j/k/l pane focus, ctrl-d closes terminal) | ADAPTER | `vscode.bindings` and `zed.bindings`, lists of `{key; command; condition; arguments;}` | the bindings of today |
| E6 | vscode/foreign_code/settings.json:9; zed/foreign_code/settings.json:7 | cursor blinking off (vscode `solid`); vscode terminal cursor blinks (:120) | PORT | `appearance.cursor.blinking` | off |
| E7 | vscode/foreign_code/settings.json:15; zed/foreign_code/settings.json:104-106 | minimap off | PORT | `layout.minimap` | off |
| E8 | vscode/foreign_code/settings.json:16-17; zed/foreign_code/settings.json:118-123 | scroll bars hidden | PORT | `layout.scroll_bars` | hidden |
| E9 | vscode/foreign_code/settings.json:10,123; vscode:13 | font ligatures on, letter spacing -0.5, not taken from `appearance.fonts.monospace` | PORT (appearance) | `appearance.fonts.monospace.{ligatures,letter_spacing}` on the font port, or editors `typography.{ligatures,letter_spacing}` | on, -0.5 |
| E10 | vscode/foreign_code/settings.json:18-93 | italics removed for about 50 scopes | PORT | `appearance.italics` | off |
| E11 | vscode/foreign_code/settings.json:125-126; zed/foreign_code/settings.json:144 | integrated terminal scrollback 50000 lines, persistent 10000, history 1000 | PORT | `terminal.scrollback.{lines,persistence}` | 50000, 10000 |
| E12 | vscode/foreign_code/settings.json:119; zed/foreign_code/settings.json:143 | copy on select in the terminal | PORT | `terminal.selection.copy` | on |
| E13 | vscode/foreign_code/settings.json:113,135,98; zed/foreign_code/settings.json:2,138-141 | update checks off, extension update checks off, telemetry off | PORT | `privacy.telemetry`, `updates.presence` | off, off |
| E14 | vscode/foreign_code/settings.json:3-5 | built in chat and AI features off | PORT | `assistance.presence` | off |
| E15 | vscode/foreign_code/settings.json:114-115; zed/foreign_code/settings.json:125-127 | workspace trust: banner never, untrusted files open, zed trusts every worktree | PORT | `trust.workspaces` enum `all`/`prompt` | `all` |
| E16 | vscode/foreign_code/settings.json:144; zed/foreign_code/settings.json:30 | icon theme `vscode-icons` / `VSCode Icons for Zed (Dark)`, fixed dark even in light mode | PORT (appearance) | `appearance.icons` (theme name per mode) | today's names |
| E17 | vscode/default.nix:98-101 | theme names `One Dark Darker` / `Default Light Modern` | ADAPTER | `vscode.appearance.theme_names.{dark_mode,light_mode}` | today's names |
| E18 | vscode/foreign_code/settings.json:145 | startup editor none | ADAPTER | `vscode.startup.editor` | `none` |
| E19 | vscode/foreign_code/settings.json:96-97 | explorer confirm delete and drag off | PORT | `confirmation.{deletion,movement}` | off |
| E20 | vscode/foreign_code/settings.json:105 | line ending `\n` | PORT | `editing.line_ending` | `lf` |
| E21 | vscode/foreign_code/settings.json:2,6,8,94-95,106-112,136-142 | per extension settings (angular strict templates, eslint, jest selector, nix env selector flakes, kubernetes completion, whichkey sort, neovim logging) | ADAPTER | `vscode.preferences` (free map merged over the file) | the file of today |
| E22 | vscode/default.nix:177-205 | 27 marketplace extensions as default, among them remote WSL, Angular, Docker, Tailwind, Jest | ADAPTER (exists) | already `extensions.packages.marketplace`; the default names one person's stack | today's list |
| E23 | vscode/default.nix:128 | password store `gnome-libsecret` whenever a keyring exists | ADAPTER | `vscode.password_store` | `gnome-libsecret` |
| E24 | vscode/default.nix:129-132,297 | `--ozone-platform-hint=auto`, `--enable-wayland-ime`, `WaylandWindowDecorations` always, desktop not passed so no x11 path | ADAPTER | `vscode.command_line.{arguments,features}` as for chromium | today's flags |
| E25 | vscode/default.nix:313 | rust-analyzer from the package set, always | ADAPTER | `vscode.language_servers.rust` (derivation) | `rust-analyzer` |
| E26 | vscode/foreign_code/view_order.sh:18-30 | order of the activity bar: explorer, search, test, debug, scm, containers, docker; extensions last | ADAPTER | `vscode.layout.activity_order` (list of view ids) | today's order |
| E27 | vscode/default.nix:387 | shell alias `vsc` = `code .` | ADAPTER | `vscode.aliases` | `{vsc = "code .";}` |
| E28 | neovim/default.nix:180-184 | aliases `nvim`, `vim`, `vi` | ADAPTER | `neovim.aliases` | the three |
| E29 | neovim/foreign_code/initialization.zsh:1 | zsh binding ctrl+n types `nvim .` | ADAPTER | `neovim.shell_bindings` (map key to text) | `{"^n" = "nvim .";}` |
| E30 | neovim/default.nix:87-98; neovim/foreign_code/merge_layout.vim:1 | diff arguments `-R -f -d -c "wincmd l"` and a fixed five tab merge layout | ADAPTER | `neovim.comparison.{difference.arguments,merge.layout}` | today's |
| E31 | neovim/default.nix:152-156 | neovim claims executables, object files and `application/octet-stream` | PORT (associations) | already reachable through `associations.defaults`; the claim itself should be `neovim.media_types` | today's three |
| E32 | zed/default.nix:47-76 | 28 auto installed extensions | ADAPTER (exists) | already `extensions` | today's |
| E33 | zed/foreign_code/settings.json:34-59,61-103 | language servers per language (CSS tailwind, Rust tailwind plus rust-analyzer), Terraform formatter `tofu fmt -`, tailwind class regexes | ADAPTER | `zed.languages.(language) = {servers; formatter;}`, `zed.language_servers.(server).settings` | today's |
| E34 | zed/foreign_code/settings.json:60 | direnv loaded through `shell_hook` | ADAPTER | `zed.environment.loading` | `shell_hook` |
| E35 | zed/foreign_code/settings.json:18-28,107-115 | inline blame delay 200 ms, git panel width 300 tree view, project panel width 300, outline dock right | ADAPTER | `zed.panels.(panel) = {width; dock;}`, `zed.blame.delay` | today's |
| E36 | zed/foreign_code/settings.json:29 | 24 hour clock | PORT (region) | read from `region` instead of fixed | `hour24` |
| E37 | zed/foreign_code/settings.json:158-161 | which key delay 300 ms | ADAPTER | `zed.which_key.delay` | 300 ms |
| E38 | zed/foreign_code/tasks.json:1-58 | tasks `file_finder`, `fulltext_search`, `find_selected_text` through television | ADAPTER | `zed.tasks` (list), finder program as a dependency on a text search port | today's three |
| E39 | zed/foreign_code/version_control_task.json:6 and keymap.json `space g g` | task label `lazygit` although the client is any adapter of `version_control.clients` | ADAPTER | label from the client interface | client command |
| E40 | zed/default.nix:145,256 | television always installed | ADAPTER | follows E38 | installed |
| E41 | zed/foreign_code/settings.json:5-6,13-16,31-33,116-117,124,128-137,146-152 | close on delete, bracket colours, symbols, excerpt lines 3/10, indent guides, rounded selection off, scroll beyond last line off, tab bar buttons off, tabs show git status and errors, title bar menus, smartcase, scroll margin 0 | ADAPTER | `zed.preferences` (free map merged over the file) | the file of today |

### files.manager (yazi)

Already declared: port `default_manager`, `appearance`, `shortcuts`; yazi `package`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| F1 | files/manager/yazi/foreign_code/yazi.toml:2-3 | hidden files shown, symlink targets not shown | PORT | `listing.{hidden_files,link_targets}` | shown, hidden |
| F2 | files/manager/yazi/foreign_code/keymap.toml:1-23 | bindings `y` yank as URI list, `l` smart enter, `d` removes with `rm -rf` instead of the trash, `n` maximise preview, `R` rsync copy | ADAPTER | `yazi.bindings` (list of `{keys; command; description;}`) | today's five |
| F3 | files/manager/yazi/foreign_code/keymap.toml:13 | deletion is permanent (`rm -rf`), no trash | PORT | `deletion.mode` enum `permanent`/`trash` | `permanent` |
| F4 | files/manager/yazi/foreign_code/client_binding.toml:4 | version control client on `g i` | ADAPTER | `yazi.bindings.client` (keys) | `["g" "i"]` |
| F5 | files/manager/yazi/foreign_code/initialization.zsh:9 | zsh ctrl+o opens `y` | PORT | `shell.binding` (key that opens the manager) | `^o` |
| F6 | files/manager/yazi/default.nix:61 | shell command name `y` | PORT | `shell.command` | `y` |
| F7 | files/manager/yazi/default.nix:63-71 | seven plugins: full-border, git, mediainfo, piper, rsync, smart-enter, toggle-pane | ADAPTER | `yazi.plugins` (list of names, or map name to package) | today's seven |
| F8 | files/manager/yazi/default.nix:72-89 | sixteen helper programs always on PATH (exiftool, glow, hexyl, eza, rsync, zoxide, ...) | ADAPTER | `yazi.helper_programs` | today's sixteen |
| F9 | files/manager/yazi/foreign_code/init.lua:2 | border style `rounded` | PORT (appearance) | `appearance.border` or `yazi.border` | `rounded` |
| F10 | files/manager/yazi/foreign_code/init.lua:3-23 | status line shows link target and owner:group in magenta | ADAPTER | `yazi.status.{link_target,ownership}` | on, on |
| F11 | files/manager/yazi/foreign_code/yazi.toml:5-7 | fallback opener for every file is `edit` | PORT | `opening.fallback` (role: editor) | `edit` |
| F12 | files/manager/yazi/foreign_code/yazi.toml:9-47 | previewers: hexyl for everything, tar listing, glow for Markdown, mediainfo for audio, video, image, subtitles; git fetcher | ADAPTER | `yazi.previewers` (list of `{pattern; program;}`) | today's |
| F13 | files/manager/yazi/foreign_code/yazi.toml:38 | glow style `dark` fixed, not from `appearance.theme.mode` | ADAPTER (theme) | derive from theme mode | `dark` |
| F14 | files/manager/yazi/foreign_code/yazi.toml:49-52 | preview image delay 0, maximum 1000 x 1000 | ADAPTER | `yazi.preview.{delay,size.{width,height}}` | 0, 1000, 1000 |
| F15 | files/manager/yazi/foreign_code/table_previewer.toml:4 | only `*.csv` goes to the highlighter | ADAPTER | `yazi.previewers.highlighter.patterns` | `["*.csv"]` |
| F16 | files/manager/yazi/foreign_code/termfilechooser.conf:3 | file chooser starts in `$HOME` | PORT | `file_chooser.start_directory` (name of a location of `directories`) | home |
| F17 | files/manager/yazi/default.nix:228-234 | the termfilechooser portal is always installed when a terminal exists | PORT | `file_chooser.presence` | on |

### files.remote_storage (rclone)

Already declared: port `name`, `service`; rclone `secret_files`, `cache.{mode,size}`,
`polling.interval`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| R1 | files/remote_storage/rclone/default.nix:234-248 | synchronization every 600 s, retry 600 s | PORT | `synchronization.interval` | 600000 ms |
| R2 | files/remote_storage/rclone/default.nix:242-243 | `--transfers=4`, `--bwlimit=8.5M` | ADAPTER | `rclone.synchronization.{transfers,bandwidth}` | 4, `8.5M` |
| R3 | files/remote_storage/rclone/default.nix:240-241 | `--check-first`, `--cutoff-mode soft` | ADAPTER | `rclone.synchronization.{check_order,cutoff}` | first, soft |
| R4 | files/remote_storage/rclone/default.nix:237 | synchronization is `sync` (one way, deletes locally) from the remote | PORT | `synchronization.direction` enum `download`/`bidirectional` | `download` |
| R5 | files/remote_storage/rclone/default.nix:211-214 | mount retries `about` every 30 s forever | ADAPTER | `rclone.mount.retry.interval` | 30000 ms |
| R6 | files/remote_storage/rclone/default.nix:220 | VFS cache in `$XDG_RUNTIME_DIR` (RAM) | ADAPTER | `rclone.cache.directory` | runtime directory |
| R7 | files/remote_storage/rclone/default.nix:215-220 | no `--vfs-cache-max-age`, `--dir-cache-time`, `--vfs-read-chunk-size`, `--buffer-size` | ADAPTER | `rclone.cache.{age,directory_time}`, `rclone.reading.{chunk,buffer}` | rclone defaults |
| R8 | files/remote_storage/rclone/default.nix:109-110 | mount at `.local/share/storage/<name>`, copy at `.local/share/sync/<name>` | PORT | `locations.{mount,synchronization}` | today's |
| R9 | files/remote_storage/rclone/default.nix:137-140 | aliases `<name>s`, `<name>sync` | PORT | `aliases` | today's pattern |
| R10 | files/remote_storage/rclone/default.nix:274-276 | mount and synchronization both always run at login | PORT | `services.{mount,synchronization}` (presence each) | both on |
| R11 | files/remote_storage/rclone/foreign_code/crypt.conf:1-9 | always an encrypted layer: standard filename encryption, directory names encrypted, mount through the crypt | PORT | `encryption = {presence; file_names; directory_names;}` | on, standard, on |
| R12 | files/remote_storage/rclone/foreign_code/google_drive.conf:2-3 | scope `drive`, no team drive | ADAPTER | `rclone.services.google_drive.{scope,shared_drive}` | `drive`, none |
| R13 | files/remote_storage/rclone/default.nix:175-181 | unmount kills users after 10 s, gives up after 15 s | ADAPTER | `rclone.unmount.{termination,limit}` | 10 s, 15 s |
| R14 | files/remote_storage/rclone/default.nix:258 | rclone-browser always installed | ADAPTER | `rclone.browser.presence` | on |

### files.removable_storage (udiskie)

Already declared: `automount`, `notification`, `tray`. Missing:

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| U1 | files/removable_storage/udiskie/default.nix:25 | no file manager handed to udiskie (`file_manager` option unset), no password prompt program | ADAPTER | `udiskie.file_manager` from the `files.manager` dependency, `udiskie.password_prompt` | unset |
| U2 | files/removable_storage/udiskie/default.nix:40-44 | no device filters (`ignore`, `options` per device) | ADAPTER | `udiskie.devices.(device) = {inclusion; mount_options;}` | `{}` |

### files.directories (xdg_user_dirs)

Already declared: `locations`, `collections`, `contents`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| D1 | files/directories/xdg_user_dirs/default.nix:158-163 | base directories `.cache`, `.config`, `.local/share`, `.local/state` | PORT | `bases.{cache,configuration,data,state}` | today's |
| D2 | files/directories/xdg_user_dirs/default.nix:168 | `user-dirs.conf` `enabled=False` | ADAPTER | none needed (declarative by design); listed for completeness only | off |

### media.player (mpv)

Already declared: port `default_player`, `appearance`; mpv `package`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| M1 | media/player/mpv/foreign_code/input.conf:1-5 | bindings `S` cycle subtitles, `h`/`l` seek 5 s, `j`/`k` seek 60 s | PORT | `bindings.seeking.{short,long}` (keys and durations) plus ADAPTER `mpv.bindings` for the rest | today's |
| M2 | media/player/mpv/default.nix:39 | scripts: only `mpris` | ADAPTER | `mpv.scripts` (list of derivations) | `[mpris]` |
| M3 | media/player/mpv/default.nix:94-97; foreign_code/merge-audio-tracks.lua | every multi track file is mixed into one track (amix, normalize 0) | PORT | `audio.track_mixing` | on |
| M4 | media/player/mpv/foreign_code/mpv.conf | OSD font and size not taken from `appearance.fonts.text`; no `hwdec`, `profile`, `save-position-on-quit`, `slang`/`alang` (from `region`), screenshot directory (from `directories.collections.screenshots`) | PORT and ADAPTER | port: `appearance.fonts` dependency, `playback.{resumption,languages}`; adapter: `mpv.decoding.hardware`, `mpv.profile`, `mpv.options` (free map) | mpv defaults |
| M5 | media/player/mpv/default.nix:74-76 | without a theme no `mpv.conf` is written at all, so no option can be set | ADAPTER | follows M4 | none |
| M6 | media/player/mpv/default.nix:21-38 | sixteen video media types; no audio types | ADAPTER | `mpv.media_types` | today's |

### media.music.player (ncmpcpp) and media.music.server (mpd)

Already declared: player port none; ncmpcpp `package`; server port `default_server`; mpd `package`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| N1 | media/music/player/ncmpcpp/foreign_code/bindings:1-60 | about 30 vim style key bindings | ADAPTER | `ncmpcpp.bindings` (map key to list of actions) | today's |
| N2 | media/music/player/ncmpcpp/foreign_code/config:18 | crossfade 5 s | PORT (server) | `music.server.playback.crossfade` | 5000 ms |
| N3 | media/music/player/ncmpcpp/foreign_code/config:17,20 | connection timeout 5 s, port 6600 while the server is a socket | ADAPTER | `ncmpcpp.connection.timeout`; port taken from the server interface | 5 s |
| N4 | media/music/player/ncmpcpp/foreign_code/config:28 | start screen media library | ADAPTER | `ncmpcpp.startup.screen` | `media_library` |
| N5 | media/music/player/ncmpcpp/foreign_code/config:12 | lyrics directory `~/.local/share/lyrics` | ADAPTER | `ncmpcpp.lyrics.directory` | today's |
| N6 | media/music/player/ncmpcpp/foreign_code/config:3,14-15,21 | column modes, primary tag `album_artist`, no split by date, ignore leading "The" | ADAPTER | `ncmpcpp.library.{primary_tag,date_split,article_omission}`, `ncmpcpp.layout.{browser,playlist}` | today's |
| N7 | media/music/player/ncmpcpp/foreign_code/config:1-2,25-27 | header, song list and status formats | ADAPTER | `ncmpcpp.formats.{header,song_list,status,library}` | today's |
| N8 | media/music/player/ncmpcpp/foreign_code/config:4-9,13,22-24,29-30 | colours magenta, cyan, white, black, blue, red as fixed names, not from `appearance.theme` | PORT (appearance) | add `appearance` to the music player port and map palette roles | today's colours |
| N9 | media/music/player/ncmpcpp/foreign_code/visualizer:3 | visualizer type `spectrum` | ADAPTER | `ncmpcpp.visualizer.kind` | `spectrum` |
| N10 | media/music/player/ncmpcpp/default.nix:49-52 | visualizer and clock compiled in | ADAPTER | already `package`; fine | - |
| N11 | media/music/server/mpd/foreign_code/mpd.conf:9-19 | outputs: fifo at 44100:16:2 and PipeWire | PORT | `outputs.(output) = {kind; format;}` | today's two |
| N12 | media/music/server/mpd/foreign_code/mpd.conf:22-23 | auto update on, zeroconf off | ADAPTER | `mpd.library.update`, `mpd.announcement` | on, off |
| N13 | media/music/server/mpd/foreign_code/mpd.conf:2-5; default.nix:58 | playlists, database, state, stickers under `.config/mpd` | ADAPTER | `mpd.data_directory` | `.config/mpd` |
| N14 | media/music/server/mpd/default.nix:87-89,141-144 | MPRIS bridge always runs | PORT | `media_control.presence` | on |
| N15 | media/music/server/mpd/default.nix:108 | library is always the `music` location | PORT | `library.location` (name of a directory location) | `music` |

### documents.viewer (zathura) and documents.office (libreoffice)

Already declared: viewer port `default_viewer`, `appearance`; zathura `package`; office port
`default_office_suite`; libreoffice `package`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| Z1 | documents/viewer/zathura/foreign_code/zathurarc:7-16 | bindings `D` page mode, `J`/`K` zoom, `R` rotate, `d`/`u` half page, `g` top, `i` recolour, `p` print, `r` reload | ADAPTER | `zathura.bindings` (map key to command) | today's ten |
| Z2 | documents/viewer/zathura/foreign_code/zathurarc:3 | selection goes to `clipboard`, not primary | PORT | `selection.target` enum `clipboard`/`primary` | `clipboard` |
| Z3 | documents/viewer/zathura/foreign_code/zathurarc:2 | sandbox `none` | ADAPTER | `zathura.sandbox` | `none` |
| Z4 | documents/viewer/zathura/foreign_code/zathurarc:1,4-5 | page padding 1, status bar padding 0 | ADAPTER | `zathura.layout.{page_padding,status_padding}` | 1, 0 |
| Z5 | documents/viewer/zathura/foreign_code/zathurarc (absent `font`) | font not taken from `appearance.fonts.text` | PORT (appearance) | add a font dependency to the viewer port | zathura default |
| Z6 | documents/viewer/zathura/foreign_code/synctex_editor:1 | inverse search is `<editor> --headless -c "VimtexInverseSearch ..."`, a neovim and vimtex command, used with whatever editor is default | ADAPTER | `zathura.synctex.command`, or an inverse search invocation in the editor interface | today's text |
| Z7 | documents/viewer/zathura/default.nix:69 | only `application/pdf`, while zathura with plugins reads djvu, epub, PostScript | ADAPTER | `zathura.media_types` and `zathura.plugins` | `application/pdf` |
| L1 | documents/office/libreoffice/default.nix:118-137 | no settings beyond the package: no language pack or dictionaries from `region`, no theme, no macro security level | PORT and ADAPTER | port `dictionaries`, `appearance`; adapter `libreoffice.security.macros` | none |

### images.viewer (swayimg) and images.editor (gimp)

Already declared: both ports `default_viewer` / `default_editor`; both adapters `package`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| I1 | images/viewer/swayimg/foreign_code/init.lua:3-11 | vim keys `h/k` previous, `j/l` next, `g`/`G` first and last, `q` quit, in viewer and gallery | ADAPTER | `swayimg.bindings.{viewer,gallery}` | today's |
| I2 | images/viewer/swayimg/foreign_code/init.lua:1 | adjacent files are loaded into the list | ADAPTER | `swayimg.listing.adjacent_files` | on |
| I3 | images/viewer/default.nix (port) and swayimg | the viewer port has no `appearance`: background, font and colours of swayimg are its defaults | PORT | `appearance` (theme, fonts.text) like the other viewers | none |
| I4 | images/viewer/swayimg/default.nix:15-29 | thirteen media types | ADAPTER | `swayimg.media_types` | today's |

### terminal (kitty)

Already declared: port `default_terminal`, `appearance` (fonts.monospace, theme); kitty
`package`, `remote_control.socket`, `shell`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| T1 | terminal/kitty/foreign_code/kitty.conf (no `map`) | no key bindings declared, so a person cannot rebind copy, paste, tabs, splits | PORT | `bindings` (map action to keys) | kitty defaults |
| T2 | terminal/kitty/foreign_code/kitty.conf (no `scrollback_lines`) | scrollback is kitty's default 2000 | PORT | `scrollback.lines` | 2000 |
| T3 | terminal/kitty/foreign_code/kitty.conf:7 | audio bell off | PORT | `bell` enum `audio`/`visual`/`silence` | `silence` |
| T4 | terminal/kitty/foreign_code/kitty.conf:5 | confirmation on closing a window off | PORT | `confirmation.closing` | off |
| T5 | terminal/kitty/foreign_code/kitty.conf:6 | dynamic background opacity on, but no opacity value from `appearance` | PORT (appearance) | `appearance.opacity` | 1.0 |
| T6 | terminal/kitty/foreign_code/kitty.conf:9 | URLs open with the default program | PORT | `links.opener` | default |
| T7 | terminal/kitty/foreign_code/kitty.conf:3 | remote control `socket-only` | ADAPTER | `kitty.remote_control.access` enum | `socket_only` |
| T8 | terminal/kitty/foreign_code/kitty.conf:4 | config reload on signal off (`-1`) | ADAPTER | `kitty.configuration.reload` | off |
| T9 | terminal/kitty/foreign_code/kitty.conf:1; initialization.zsh:1-6 | shell integration `no-rc`, sourced by hand | ADAPTER | `kitty.shell_integration.features` | `no-rc` |
| T10 | terminal/kitty/default.nix:128 | alias `kssh` = `kitten ssh` | ADAPTER | `kitty.aliases` | `{kssh = "kitten ssh";}` |
| T11 | terminal/kitty/default.nix:27 | only three palette marks are used | ADAPTER | none (kitty limit); plumbing | 3 |
| T12 | terminal/kitty/foreign_code/kitty.conf (no padding, cursor, tab bar) | window padding, cursor shape and blink, tab bar style are kitty defaults | PORT and ADAPTER | port `appearance.{padding,cursor}`, adapter `kitty.tab_bar.style` | kitty defaults |
| T13 | terminal/kitty/default.nix:58 | remote control socket default `unix:/tmp/kitty` in a world writable location | ADAPTER (exists) | default could be below `$XDG_RUNTIME_DIR` | `unix:/tmp/kitty` |

### text.viewer (bat) and text.search (ripgrep)

Already declared: viewer port `default_viewer`, `appearance`; bat `package`; search port
`paths`, `case`, `lines`; ripgrep `package`, `line_numbers`. ripgrep is the model the rest
should follow.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| V1 | text/viewer/bat/foreign_code/config:1 | only `--theme`; style (numbers, grid, header), paging, tab width, wrapping are bat defaults | PORT and ADAPTER | port `lines.{numbers,wrapping}`, `paging`; adapter `bat.style.components`, `bat.tab_width` | bat defaults |
| V2 | text/viewer/bat/default.nix:62 | without a theme no config file at all | ADAPTER | follows V1 | none |
| V3 | text/viewer/bat/default.nix:74 | command `bat --color=always` | ADAPTER | none, plumbing for previewers | - |
| V4 | text/viewer/bat/default.nix (no `map-syntax`) | no syntax mapping per file name | ADAPTER | `bat.syntaxes.(pattern)` | `{}` |

### mail.accounts, mail.synchronization (isync), mail.clients (neomutt, thunderbird)

Already declared: accounts `address`, `display_name`, `login.{name,password_file}`,
`servers.{submission,retrieval}.{host,port}`, collection `default_account`; synchronization
`default_synchronizer`, `mailbox_directory`, `interval`; clients `appearance`; neomutt
`package`, `terminal_command`; thunderbird `package`, `profile_name`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| A1 | mail/synchronization/isync/foreign_code/account.isyncrc:7; account.msmtprc:7-8; isync/default.nix:138-139; thunderbird/default.nix:56,62 | transport security is always implicit TLS (IMAPS, `tls_starttls off`, socketType 3, try_ssl 3); STARTTLS servers cannot be declared | PORT (accounts) | `servers.(server).encryption` enum `implicit_tls`/`starttls` | `implicit_tls` |
| A2 | isync/foreign_code/account.isyncrc:2; thunderbird/default.nix:59; neomutt/foreign_code/neomuttrc:99 | login mechanism `LOGIN` (thunderbird authMethod 3, neomutt `gssapi:login`); no OAuth2 or XOAUTH2 | PORT (accounts) | `login.mechanism` enum `password`/`oauth` | `password` |
| A3 | isync/foreign_code/account.isyncrc:3; account.msmtprc:9; neomutt/foreign_code/neomuttrc:184 | `/etc/ssl/certs/ca-certificates.crt` | ADAPTER | plumbing, but a path of the host; should come from a certificate port | today's |
| A4 | isync/foreign_code/account.isyncrc:19-27 | channel: create both, expunge both, remove none, `MaxMessages 10000`, unread retained, all folders | PORT (synchronization) | `retention.messages` (limit), `folders.patterns`, `deletion.propagation` | 10000, `*`, both |
| A5 | isync/default.nix:133 | push notifications watch only `Inbox` | PORT (synchronization) | `notification.folders` | `["Inbox"]` |
| A6 | isync/default.nix:127 | notification text `===> 📬 <===` / `Mail received` | PORT (synchronization) | `notification.{presence,summary,body}` | on, today's text |
| A7 | isync/default.nix:146-156,284-287 | push (goimapnotify) service always runs per account beside the interval | PORT (synchronization) | `push.presence` | on |
| A8 | isync/foreign_code/notmuch.ini:10-11 | new mail tags `unread;inbox`, ignored files | ADAPTER | `isync.index.{tags,ignored_files}` | today's |
| A9 | isync/foreign_code/notmuch.ini:7 | flags synchronized with maildir | ADAPTER | `isync.index.flag_synchronization` | on |
| A10 | isync/foreign_code/notmuch.ini:2 | gpg path `gpg` | ADAPTER | plumbing (should be a store path); listed only as a correctness note | - |
| A11 | isync/default.nix:279-282 | msmtp queue and log in `.local/share/msmtp`, notmuch git in `.local/share/notmuch/nmbug` | ADAPTER | `isync.queue.directory` | today's |
| C1 | mail/clients/neomutt/default.nix:117-123 | desktop binding SUPER+E opens neomutt | PORT (clients) | `launcher.chord = {modifiers; key;}` | SUPER+E |
| C2 | mail/clients/thunderbird/default.nix:139-148 | desktop binding SUPER+SHIFT+E opens thunderbird | PORT (clients) | same `launcher.chord` per adapter entry | SUPER+SHIFT+E |
| C3 | mail/clients/neomutt/foreign_code/neomuttrc:10-53 | about 40 vim style bindings and sidebar bindings | ADAPTER | `neomutt.bindings` (list of `{menus; key; function;}`) | today's |
| C4 | mail/clients/neomutt/foreign_code/neomuttrc:56-77 | folder macros for Inbox, Drafts, Junk, Trash, Sent, Archive (g/M/C prefixes) | PORT (accounts) | `folders.{drafts,junk,trash,sent,archive}` names; ADAPTER `neomutt.macros` | today's names |
| C5 | mail/clients/neomutt/foreign_code/account.neomuttrc:15-21 | folder names `Drafts`, `Sent`, `Inbox`, `Trash` | PORT (accounts) | `folders` as in C4 | today's |
| C6 | mail/clients/neomutt/foreign_code/neomuttrc:85-106 | date format `%y/%m/%d %I:%M%p` (12 hour, not from `region`), index format, mail check 60 s, reverse date sort, charset `us-ascii:utf-8`, fast reply, include, reverse name | PORT and ADAPTER | port `sorting`, `checking.interval`; date from `region`; adapter `neomutt.formats.{date,index}` | today's |
| C7 | mail/clients/neomutt/foreign_code/neomuttrc:110-182 | about 70 fixed colour lines (yellow, red, cyan, ...) besides the palette theme file | PORT (appearance) | map onto palette roles in `theme.neomuttrc` and drop the fixed block | today's colours |
| C8 | mail/clients/neomutt/foreign_code/account.neomuttrc:9-12 | sidebar visible, short path, width 22, format | ADAPTER | `neomutt.sidebar.{presence,width,format}` | on, 22 |
| C9 | mail/clients/neomutt/foreign_code/account.neomuttrc:3-6 | crypt autosign off, opportunistic encryption off | PORT (clients) | `signature.{automatic,encryption}` (could follow `version_control.signature` style keys) | off, off |
| C10 | mail/clients/neomutt/foreign_code/neomuttrc:7 | `delete = yes` without asking | PORT (clients) | `confirmation.deletion` | off |
| C11 | mail/clients/neomutt/foreign_code/mailcap:2,4 | `text/html` and `image/*` open in the document viewer, not the browser or the image viewer | PORT (clients) | depend on `browsers` and `images.viewer`; or `opening.(media_type)` role map | document viewer |
| C12 | mail/clients/neomutt/foreign_code/mailcap:3 | HTML rendering through lynx at width 1024 | ADAPTER | `neomutt.html.{program,width}` | lynx, 1024 |
| C13 | mail/clients/neomutt/foreign_code/account.neomuttrc:20 | `virtual-mailboxes "My INBOX"` with query `tag:inbox` | ADAPTER | `neomutt.virtual_mailboxes.(name).query` | today's |
| C14 | mail/clients/neomutt/foreign_code/neomuttrc:95 | address book is abook | PORT | `contacts` dependency on a contacts port | abook |
| C15 | mail/clients/thunderbird/default.nix:106-107 | external GnuPG off, default client check off | ADAPTER | `thunderbird.encryption.external_keys`, `thunderbird.default_check` | off, off |
| C16 | mail/clients/thunderbird/default.nix:53 | login at startup on | ADAPTER | `thunderbird.startup.login` | on |
| C17 | mail/clients/thunderbird/default.nix:101 | a stray `account1` is always appended to the account list | ADAPTER | none; looks like a defect, not a setting | - |
| C18 | mail/clients/thunderbird/default.nix (no extension or policy support) | no policies (telemetry, updates) unlike firefox | ADAPTER | `thunderbird.policies` | firefox-like set |
| C19 | mail/clients/neomutt/foreign_code/neomuttrc:1-2 | header and message caches in `.cache/neomutt` | ADAPTER | plumbing; listed for completeness | - |

### chat.clients (discord, element, fractal, teams_for_linux, irssi, weechat)

Already declared: port none at all; discord `arguments`; irssi `nick`; weechat `scripts`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| H1 | chat/clients/default.nix:5-10 | the port has no settings: no `default_client`, no `appearance`, no autostart | PORT | `default_client`, `appearance`, `startup.clients` (list of selections) | null, `{}`, `[]` |
| H2 | chat/clients/discord/default.nix:45 | feature `WebRTCPipeWireCapturer` always on | ADAPTER | `discord.command_line.features` (as chromium) | on |
| H3 | chat/clients/element/default.nix, teams_for_linux/default.nix | no settings at all, not even `package` or `arguments` | ADAPTER | `package`, `command_line.{arguments,features}` | today's package |
| H4 | chat/clients/fractal/default.nix:133 | package not a setting | ADAPTER | `fractal.package` | `fractal` |
| H5 | chat/clients/irssi/foreign_code/config:10-27 | one network, Libera.Chat at `irc.libera.chat:6697`, TLS verified, autoconnect; no channels | ADAPTER | `irssi.networks.(network) = {servers = [{address; port; encryption; connection;}]; channels;}` | Libera.Chat as today |
| H6 | chat/clients/irssi/foreign_code/config:3 | settings autosave off | ADAPTER | none needed (declarative by design) | off |
| H7 | chat/clients/irssi/default.nix:41 | package not a setting | ADAPTER | `irssi.package` | `irssi` |
| H8 | chat/clients/weechat/default.nix:97-106 | eight default scripts | ADAPTER (exists) | already `scripts` | today's |
| H9 | chat/clients/weechat/default.nix:121-131,148 | always started at login inside a detached `screen` session `weechat-screen` | ADAPTER | `weechat.session = {presence; multiplexer; name;}` (multiplexer from `session.shell.multiplexer`) | on, screen, `weechat-screen` |
| H10 | chat/clients/weechat/default.nix (no networks, no `weechat.conf`) | no servers, nick, colours or key bindings | ADAPTER | `weechat.networks` as H5, `weechat.nick` | none |

### development.version_control (git), clients (lazygit), forges (gh)

Already declared: port `author`, `signature`; git `packages`; clients `default_client`,
`appearance`; lazygit `packages`; forges `appearance`; gh `packages`, `token_file`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| G1 | development/version_control/git/default.nix:131 | default branch `main` | PORT | `branches.default` | `main` |
| G2 | development/version_control/git/default.nix:132 | pull merges (`pull.rebase = false`) | PORT | `pulling.strategy` enum `merge`/`rebase`/`fast_forward` | `merge` |
| G3 | development/version_control/git/default.nix:133-136 | push `current`, remote set up automatically | PORT | `pushing.{target,upstream}` | `current`, automatic |
| G4 | development/version_control/git/default.nix:127-130 | whitespace `trailing-space,space-before-tab`, `autocrlf = input` | PORT | `text.{whitespace_errors,line_ending}` | today's |
| G5 | development/version_control/git/default.nix:122-125,139 | diff and merge tool never prompt, no backup | ADAPTER | `git.comparison.{prompt,backup}` | off, off |
| G6 | development/version_control/git/default.nix:199-201 | credential helper `libsecret` before forge helpers | PORT | depends on `security.keyring`, or `credentials.store` | `libsecret` |
| G7 | development/version_control/git/default.nix:189-195 | commits and tags both signed whenever a signature exists | PORT | `signature.subjects` list `commit`/`tag`/`push` | commit, tag |
| G8 | development/version_control/git/default.nix:117 | `sendemail.envelopeSender = auto` | ADAPTER | plumbing | - |
| G9 | development/version_control/git/foreign_code/attributes:1 | `*.pdf diff=pdf`, but no `diff.pdf.textconv` is declared, so the attribute is inert | ADAPTER | `git.attributes` (map pattern to attributes) plus `git.text_conversions` | today's line |
| G10 | development/version_control/git/default.nix:64,238 | git-flow always installed | ADAPTER (exists) | `packages.branching` is required; make it optional | installed |
| G11 | development/version_control/git (absent) | no aliases, no `rerere`, no `fetch.prune`, no ignore file | PORT and ADAPTER | port `ignored_files`; adapter `git.aliases`, `git.options` (free map) | none |
| K1 | development/version_control/clients/lazygit/foreign_code/config.yml:91-216 | about 120 key bindings | ADAPTER | `lazygit.bindings` (map of `context.action` to key) | today's |
| K2 | development/version_control/clients/lazygit/foreign_code/config.yml:21-22 | main branches `master`, `main` | PORT (version_control) | `branches.main` (list), shared with G1 | `[master main]` |
| K3 | development/version_control/clients/lazygit/foreign_code/config.yml:9-11 | commit messages wrapped at 72, no sign off | PORT (version_control) | `commits.message.width`, `commits.sign_off` | 72, off |
| K4 | development/version_control/clients/lazygit/foreign_code/config.yml:220-224 | refresh 10 s, fetch interval 60 s but auto fetch off; update check every 14 days by prompt | ADAPTER | `lazygit.refresh.{interval,fetching}`, `lazygit.updates` | 10 s, off, prompt every 14 days |
| K5 | development/version_control/clients/lazygit/foreign_code/config.yml:32-33 | diff renderer difftastic | ADAPTER (exists partly) | `packages.comparison` exists; renderer choice `lazygit.comparison.renderer` | difftastic |
| K6 | development/version_control/clients/lazygit/foreign_code/config.yml:38-89 | GUI: rounded border, side panel 0.3333, time formats `3:04PM` and `02 Jan 06` (not from `region`), icons off, file tree on, random tips on, mouse on | ADAPTER | `lazygit.layout`, `lazygit.formats.{time,date}` | today's |
| K7 | development/version_control/clients/lazygit/default.nix:84; foreign_code/initialization.zsh:1 | alias `g`, zsh ctrl+g opens it | PORT (clients) | `shell.{alias,binding}` | `g`, `^g` |
| K8 | development/version_control/clients/lazygit/foreign_code/config.yml:6 | `autoStageResolvedConflicts`, `fetchAll`, `skipHookPrefix WIP`, topo order graph | ADAPTER | `lazygit.git` (free map) | today's |
| Q1 | development/version_control/forges/gh/foreign_code/config.yml:3 | git protocol `ssh` | PORT (forges) | `protocol` enum `ssh`/`https` | `ssh` |
| Q2 | development/version_control/forges/gh/default.nix:19-22 | credential addresses github.com, gist.github.com | ADAPTER | `gh.hosts` | today's two |
| Q3 | development/version_control/forges/gh/foreign_code/gh-dash.yml | gh-dash only gets a theme; no sections, filters or repositories | ADAPTER | `gh.dashboard.sections.{pull_requests,issues}` | gh-dash defaults |
| Q4 | development/version_control/forges/gh/default.nix:91 | gh-dash always installed | ADAPTER | `packages.dashboard` optional | installed |
| Q5 | development/version_control/forges/gh/foreign_code/config.yml (absent) | no `editor`, `pager`, `browser` from the editor and browser ports | PORT (forges) | dependencies on `text.editors` and `browsers` | gh defaults |

### development.assistants (claude_code, codex, opencode)

Already declared: port `appearance`, `instructions`; claude_code `package`,
`accounts.{names,project_sharing}`, `announcement.package`, `desktop.package`,
`agent_server.package`, `token_file`, `permission_mode`; codex `package`,
`announcement.{package,directory}`, `agent_server.package`, `trusted_projects`; opencode `package`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| S1 | development/assistants/claude_code/foreign_code/claude.sh:4 | `--dangerously-skip-permissions` always passed, so the setting `permission_mode` is overridden in every case | ADAPTER (exists) | derive from `permission_mode`; this is a defect | as `permission_mode` |
| S2 | development/assistants/claude_code/default.nix:377 | effort level `high` | PORT | `reasoning.effort` enum shared by codex | `high` (claude), `xhigh` (codex) |
| S3 | development/assistants/codex/foreign_code/config.toml:2-3 | model `gpt-5.5-codex`, effort `xhigh` | PORT and ADAPTER | port `reasoning.effort`; adapter `codex.model` | today's |
| S4 | development/assistants/codex/foreign_code/config.toml:1,4 | approval `never`, sandbox `danger-full-access` | PORT | `permissions.mode` (claude has `permission_mode` as adapter setting; lift it to the port) and `permissions.sandbox` | never, full access |
| S5 | development/assistants/claude_code/default.nix:134-139 | MCP servers fixed to `{}` for Claude Code and Claude Desktop | PORT | `tool_servers.(server) = {invocation; environment;}` | `{}` |
| S6 | development/assistants/claude_code/default.nix:95-109,84-89 | thirteen superpowers skills from one pinned revision; codex/foreign_code/karpathy/SKILL.md fixed | PORT | `skills.(skill) = {source;}` shared by every assistant | today's set |
| S7 | development/assistants/claude_code/default.nix:187-197 | safety hooks: unsigned commit, attribution, shell hazard, Azure DevOps write blocker | ADAPTER | `claude_code.hooks.guards` (list of names, each a known guard) | the four |
| S8 | development/assistants/claude_code/foreign_code/block-azure-devops-write.sh:1-19 | Azure DevOps writes kill every `claude` process; messages in German | ADAPTER | `claude_code.hooks.guards.azure_devops.reaction` enum `refusal`/`termination` | `termination` |
| S9 | development/assistants/claude_code/foreign_code/block-commit-attribution.py:15-30 | attribution pattern and outward programs | ADAPTER | `claude_code.hooks.guards.attribution.patterns` | today's |
| S10 | development/assistants/claude_code/default.nix:378-381 | environment `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`, `CLAUDE_CODE_IDE_SKIP_AUTO_INSTALL=1` | ADAPTER | `claude_code.environment` (map) | today's two |
| S11 | development/assistants/claude_code/default.nix:230-234 | status line usage label every 60 s | ADAPTER | `claude_code.status_line.interval` | 60000 ms |
| S12 | development/assistants/claude_code/default.nix:120-133 | announcement pack `peasant`, volume 0.7, desktop notifications off, category switches | ADAPTER | `claude_code.announcement.{pack,volume,notifications,categories}` | today's |
| S13 | development/assistants/claude_code/default.nix:114-119 | sound packs `PeonPing/og-packs` v1.3.0 | ADAPTER | `claude_code.announcement.packs` (derivation) | today's |
| S14 | development/assistants/claude_code/default.nix:179-184,226-228 | hook timeouts 10 s, 5 s, 15 s | ADAPTER | plumbing; listed only because a person may tune them | - |
| S15 | development/assistants/claude_code/default.nix:81 | configuration directory `.config/claude<account>` | ADAPTER | plumbing | - |
| S16 | development/assistants/opencode/default.nix:45-47 | only `package`: no model, provider, permissions, MCP servers | ADAPTER | follow S2-S5 through the port | opencode defaults |

### keys.agent (gnupg) and keys.card (p11_kit)

Already declared: agent port `trusted_keys`; gnupg `package`, `passphrase.prompt`,
`smart_card.options`; card port and p11_kit nothing.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| Y1 | keys/agent/gnupg/foreign_code/gpg-agent.conf:1 | only `pinentry-program`; no `default-cache-ttl`, `max-cache-ttl`, `enable-ssh-support` | PORT | `passphrase.cache.{idle,maximum}` (durations), `remote_shell.support` | gpg defaults (600 s, 7200 s), off |
| Y2 | keys/agent/gnupg/default.nix:81 | every trusted key gets ownertrust 6 (ultimate) | PORT | `trusted_keys.(key).trust` enum `ultimate`/`full`/`marginal` | `ultimate` |
| Y3 | keys/agent/gnupg/default.nix:258; card_learning.sh:20 | polling every 2 s for the Wayland display and the card | ADAPTER | `gnupg.polling.interval` | 2000 ms |
| Y4 | keys/agent/gnupg/forwarded_signature.sh:28 | forwarded agent answer timeout 3 s | ADAPTER | `gnupg.forwarding.timeout` | 3000 ms |
| Y5 | keys/agent/gnupg/foreign_code/initialization.zsh:2 | `GPG_TTY` exported in every zsh | ADAPTER | plumbing | - |
| Y6 | keys/card/p11_kit/default.nix:22 | card token `pkcs11:model=YubiKey%20YK5`, so only a YubiKey 5 is served | PORT | `cards.(card).token` (PKCS#11 URI) or `token_filter` | today's URI |
| Y7 | keys/card/p11_kit/default.nix:34 | provider `libykcs11.so` from yubico-piv-tool | ADAPTER | `p11_kit.provider` (derivation and library path) | ykcs11 |
| Y8 | keys/card/p11_kit/default.nix:30,43 | server socket under `/run/user/<uid>/p11-kit` | ADAPTER | plumbing | - |

### passwords (bitwarden) and secrets (sops)

Already declared: passwords port nothing, bitwarden nothing; secrets port `names`; sops
`encrypted_file`, `identities`, `directory`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| P1 | passwords/default.nix, passwords/bitwarden/default.nix:17-41 | no settings at all: no server address (self hosted Vaultwarden), no package | PORT and ADAPTER | port `server.address`; adapter `bitwarden.packages.{desktop,command_line}` | bitwarden.com, today's packages |
| P2 | passwords/bitwarden/default.nix:32 | desktop app when a desktop exists, otherwise the CLI only; never both | ADAPTER | `bitwarden.surfaces` list `desktop`/`command_line` | follows the desktop |
| P3 | passwords/bitwarden (absent) | no browser integration, no autostart, no SSH agent of Bitwarden | PORT | `startup.presence`, `browser_integration` | off |
| X1 | secrets/sops/default.nix:105 | every secret mode 0400 (`umask 0277`) | PORT | `secrets.(secret).mode` | `0400` |
| X2 | secrets/default.nix:16-18 | secrets are only names below one directory; no target path per secret, no owner, no restart hook | PORT | `secrets.(secret) = {path; mode;}` replacing `names` | today's layout |
| X3 | secrets/sops/default.nix:83-89 | an age key is generated when none exists | ADAPTER | `sops.identities.generation` (presence) | on |
| X4 | secrets/sops/default.nix:150-153 | `.config/sops`, `.config/sops-nix` persisted | ADAPTER | plumbing | - |

### remote.shell (openssh)

Already declared: port `hosts.(host) = {address; key_alias; account; identity; fallback;
forwardings.remote;}`; openssh nothing.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| O1 | remote/shell/default.nix:30-37 | a host has no port number | PORT | `hosts.(host).port` | null (22) |
| O2 | remote/shell/openssh/default.nix:116-125 | no agent forwarding, keepalive, connection sharing, compression, local forwards, proxy jump per host | PORT | `hosts.(host).{forwardings.{agent,local},connection_probes.interval,connection_sharing,jump}` | unset |
| O3 | remote/shell/openssh/default.nix (no `Host *`) | no defaults for every host | PORT | `defaults` (same structure as a host) | `{}` |
| O4 | remote/shell/openssh/default.nix:73-88,165-170 | ssh-agent always started at login, keys never expire (`-t` absent), socket `ssh-agent` | PORT | `agent = {presence; key_lifetime;}` | on, unlimited |
| O5 | remote/shell/openssh/default.nix:135 | adapter has no `package` setting | ADAPTER | `openssh.package` | `openssh` |
| O6 | remote/shell/openssh (absent) | no `known_hosts` declared; host keys learned at first use | PORT | `hosts.(host).host_keys` | none |

### network.connections (network_manager_applet) and network.virtual_private_network (mullvad)

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| W1 | network/connections/network_manager_applet/default.nix:13-15 | `--indicator` and always autostarted; package not a setting | ADAPTER | `network_manager_applet.{package,tray}` | indicator |
| W2 | network/virtual_private_network/mullvad/default.nix:61-65 | GUI starts minimised, monochrome icon, system notifications off | PORT | `interface.{startup,notifications}`; ADAPTER `mullvad.icon` | minimised, off, monochrome |
| W3 | network/virtual_private_network/mullvad/default.nix:102-111 | GUI always autostarted | PORT | `startup.presence` | on |
| W4 | network/virtual_private_network/default.nix:42-47 | the port has no settings: relay location, auto connect, lockdown, DNS blocking, tunnel protocol cannot be declared (Mullvad CLI could apply them) | PORT | `connection.{automatic,lockdown}`, `relay.location`, `protocol`, `name_resolution.blocking` | Mullvad defaults |

### monitoring.resources (btop)

Already declared: port `appearance`; btop `package`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| J1 | monitoring/resources/btop/foreign_code/btop.conf:2 | vim keys on | PORT | `input.mode` enum `vim`/`standard` (same key as E3) | `vim` |
| J2 | monitoring/resources/btop/foreign_code/btop.conf (absent) | update interval, shown boxes, process sorting, temperature unit (from `region`), graph style are btop defaults | PORT and ADAPTER | port `refresh.interval`, `temperature.unit`; adapter `btop.{boxes,sorting,graphs}` | btop defaults (2000 ms) |
| J3 | monitoring/resources/btop/default.nix:17 | theme name `Default` without a theme | ADAPTER | plumbing | - |

### package_manager (nix)

Already declared: port `default_package_manager`; nix `included_files`,
`machine.{flake,source}`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| PM1 | package_manager/nix/foreign_code/nixpkgs:1-10 | `~/.config/nixpkgs/config.nix` always imports NUR at a pinned revision through `fetchTarball` | ADAPTER | `nix.package_set.overlays` / `nix.package_set.configuration` (text or path), NUR as an opt in | NUR as today |
| PM2 | package_manager/nix/default.nix:38-41 | nix-output-monitor and nvd always installed | ADAPTER | `nix.helper_programs` | today's two |
| PM3 | package_manager/nix/default.nix:32,110 | alias `nix-repl-flake` | ADAPTER | `nix.aliases` | today's |
| PM4 | package_manager/nix/default.nix:89-98 | every activation deletes `~/.nix-defexpr` and `~/.nix-profile` | ADAPTER | `nix.profiles.cleanup` (presence) | on |
| PM5 | package_manager/nix/default.nix:99-100 | `nix.conf` contains only `!include` lines: no `experimental-features`, substituters, trusted keys, `max-jobs` per person | PORT | `settings` (map of nix.conf keys) beside `included_files` | `{}` |
| PM6 | package_manager/nix/default.nix:46 | the flake is registered as the collection `machine_configuration` | ADAPTER | plumbing | - |

### dictation (voxtype)

Already declared: port nothing; voxtype `package`, `model.{url,hash}`, `language`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| DI1 | dictation/voxtype/default.nix:203-215 | SUPER+T toggles recording, SUPER+SHIFT+T cancels | PORT | `bindings.{toggle,cancellation}.chord = {modifiers; key;}` | today's chords |
| DI2 | dictation/voxtype/default.nix:195 | output to the clipboard (`mode = clipboard`, `--clipboard`) | PORT | `output.target` enum `clipboard`/`typing` | `clipboard` |
| DI3 | dictation/voxtype/default.nix:196-200 | all notifications off | PORT | `notification.{start,stop,transcription}` | off |
| DI4 | dictation/voxtype/default.nix:187,192 | spoken punctuation on, translation off | PORT | `transcription.{punctuation,translation}` | on, off |
| DI5 | dictation/voxtype/default.nix:175 | language `en`, not from `region` | PORT | `language` defaulting to the region tag | `en` |
| DI6 | dictation/voxtype/default.nix:161 | Vulkan build | ADAPTER (exists) | through `package` | Vulkan |
| DI7 | dictation/voxtype/default.nix:184,188 | engine `whisper`, status icons `emoji` | ADAPTER | `voxtype.engine`, `voxtype.status.icons` | today's |
| DI8 | dictation/voxtype/default.nix:228-233 | daemon always autostarted | PORT | `startup.presence` | on |

### games (anti_cheat, launchers)

Already declared: anti_cheat port `players`; easy_anti_cheat `start_flavor`, `activation`,
`notification`; launchers nothing.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| GA1 | games/launchers/epic_games_launcher/default.nix:11 | package not a setting (version 0.133.0 pinned in package/default.nix:99) | ADAPTER | `epic_games_launcher.package` | today's |
| GA2 | games/launchers/default.nix | port has no settings: no library directory (from `directories.locations.games`), no default launcher | PORT | `library.location`, `default_launcher` | `games`, null |
| GA3 | games/anti_cheat/easy_anti_cheat/default.nix:27-28,57-62 | `/usr/local/bin/easyanticheat_eos`, `/var/lib/easyanticheat_eos` | ADAPTER | plumbing fixed by EAC | - |
| GA4 | games/anti_cheat/easy_anti_cheat/default.nix:85-90 | desktop entry text `Restart into <flavor>`, icon `system-reboot` | ADAPTER | plumbing | - |

### associations (xdg_mime)

Already declared: `defaults`.

| # | File:line | Hardwired value | Level | Proposed setting | Default |
|---|---|---|---|---|---|
| AS1 | associations/default.nix:24-44 | the roles are a fixed list; mail clients (`mailto:`), music players, game launchers, dictation, remote storage are no roles, so `x-scheme-handler/mailto` cannot be declared | PORT | add the missing ports as roles | today's roles plus the missing |
| AS2 | associations/xdg_mime/default.nix:80-86 | the same lines go to `[Added Associations]` and `[Default Applications]`; no way to remove an association | PORT | `removals` (map media type to roles) | `{}` |

### Cross cutting findings

1. **Key bindings.** Every TUI and editor ships a fixed binding file (vscode, zed, yazi, mpv,
   ncmpcpp, neomutt, zathura, swayimg, lazygit, btop vim keys, kitty none) and four desktop
   chords are fixed in adapters (neomutt SUPER+E, thunderbird SUPER+SHIFT+E, voxtype SUPER+T
   and SUPER+SHIFT+T). A port wide `input.mode` (vim or standard) plus an adapter `bindings` map
   per tool covers it; the desktop chords belong in port settings of the contributing port.
2. **Shell aliases and zsh keys.** `vsc`, `vim`, `vi`, `nvim`, `y`, `g`, `kssh`, `<name>s`,
   `nix-repl-flake`, and the zsh keys ctrl+n, ctrl+o, ctrl+g are fixed. Each belongs in an
   `aliases` / `shell.binding` setting of its adapter or port.
3. **Appearance not taken from the appearance ports.** Fixed colours in neomuttrc (about 70
   lines) and ncmpcpp, glow style `dark`, fixed icon themes, fixed borders, ligatures and letter
   spacing; no `appearance` at all on chat clients, image viewer, music player, office.
4. **Region not used.** 24 hour clock in zed, 12 hour in neomutt and lazygit, voxtype `en`,
   mpv languages, btop temperature unit, Firefox is the only adapter that reads `region`.
5. **Privacy and update policy** is set for Firefox (rich), VS Code, Zed, but not for Chromium,
   Brave, Thunderbird or OpenCode; a port level `privacy` structure removes the drift.
6. **Settings that exist but are bypassed.** `claude_code.permission_mode` is overridden by
   `--dangerously-skip-permissions` in `claude.sh`; Brave features are unioned in and cannot be
   removed; the zed version control task is labelled `lazygit` whatever the client is; zathura's
   synctex command assumes neovim and vimtex; neomutt opens HTML and images in the document
   viewer; thunderbird appends a stray `account1`; the git attribute `diff=pdf` has no driver.
7. **Ports without any setting:** chat.clients, dictation, passwords, network.connections,
   network.virtual_private_network, games.launchers, media.music.player, keys.card,
   files.removable_storage (adapter only). Adapters without even `package`: element, fractal,
   teams_for_linux, irssi (package), bitwarden, openssh, network_manager_applet,
   epic_games_launcher.

## Inventory of hardwired behaviour in src/adapter/flavors

Scope: every directory of `src/adapter/flavors` except session, applications, startup, base,
hardware and tests. Each row: write, hardwired value, PORT or ADAPTER settings, proposed path
(relative to the node of the port; adapter settings as `adapters.<name>.<path>`), default that
retains today's behaviour. "absent" means the tool default applies silently and no key exists.
Paths below are relative to `src/adapter/flavors/` unless they start with `src/`.

### network

#### flavors.network.connection

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| connection/udhcpc/default.nix:103 | `sleep 5` between scans for new interfaces | ADAPTER | `adapters.udhcpc.discovery.interval.seconds` | 5 |
| connection/udhcpc/default.nix:91-93 | every interface but `lo` and wireless ones; ignores the port setting `managed_device_kinds` | PORT | honour `managed_device_kinds`, plus `interfaces.exclusions` | `["lo"]` |
| connection/udhcpc/default.nix:100 | `udhcpc -f -i` without `-t -T -A` | ADAPTER | `adapters.udhcpc.request = {attempts; timeout.seconds; pause.seconds;}` | 3, 3, 20 (busybox) |
| connection/udhcpc/default.nix:100 | no `-x hostname:` sent | PORT | `host_name.publication` | false |
| connection/udhcpc/default.nix:33-35 | default route replaced, no metric | PORT | `route.metric` | 0 |
| connection/udhcpc/default.nix:19-31 | `$domain`/`$search` of the lease ignored | PORT | `name_servers.search_domains.acceptance` | false |
| connection/networkmanager/default.nix:59 | `pmf=1` | ADAPTER | `adapters.networkmanager.supplicant.frame_protection` (enum disabled/optional/requirement) | "optional" |
| connection/networkmanager/default.nix:60 | `bgscan="simple:30:-70:3600"` | ADAPTER | `adapters.networkmanager.supplicant.background_scan = {interval = {short.seconds; long.seconds;}; threshold.decibel_milliwatts;}` | 30, 3600, -70 |
| connection/networkmanager/default.nix:116 | driver list `nl80211,wext` | ADAPTER | `adapters.networkmanager.supplicant.drivers` | `["nl80211" "wext"]` |
| connection/networkmanager/default.nix:279 | `dhcp = "internal"` | ADAPTER | `adapters.networkmanager.dhcp.client` | "internal" |
| connection/networkmanager/default.nix:280 | `dns = "default"` | ADAPTER | `adapters.networkmanager.name_resolution.mode` | "default" |
| connection/networkmanager/default.nix:288-289 | `logging.audit = false`, `level = WARN` | ADAPTER | `adapters.networkmanager.logging = {level; audit;}` | "warning", false |
| connection/networkmanager/default.nix:292-293 | cloned MAC `preserve` for ethernet and wifi | PORT | `hardware_address = {ethernet; wifi;}` (enum preservation/permanence/randomization/stability) | "preservation" |
| connection/networkmanager/default.nix:296 | `wifi.scan-rand-mac-address = true` | PORT | `wifi.scan.hardware_address` | "randomization" |
| connection/networkmanager/default.nix:297 | `wifi.backend = wpa_supplicant` | ADAPTER | `adapters.networkmanager.wifi.backend` (wpa_supplicant/iwd) | "wpa_supplicant" |
| connection/networkmanager/default.nix:202,223 | `autoconnect = true` on every profile | PORT (src/core/network/default.nix:90,100) | `wifi.networks.(network).start`, `ethernet.networks.(network).start` (automatic/manual) | "automatic" |
| connection/networkmanager/default.nix:207 | `mode = infrastructure` | PORT | `wifi.networks.(network).mode` | "infrastructure" |
| connection/networkmanager/default.nix:210 | `key-mgmt = wpa-psk` only, no WPA3/SAE, no enterprise | PORT | `wifi.networks.(network).security` (wpa_personal/wpa3_personal/enterprise/open) | "wpa_personal" |
| connection/networkmanager/default.nix:205-208 | hidden SSID not expressible | PORT | `wifi.networks.(network).concealment` | false |
| connection/networkmanager/default.nix:276-299 | no connectivity check, no `[connectivity]` section | ADAPTER | `adapters.networkmanager.connectivity = {uri; interval.seconds;}` | absent (off) |

#### flavors.network.names.resolution

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| names/resolution/openresolv/default.nix:41 | `resolv_conf_options='edns0'` | PORT | `options = {extension_mechanism; timeout.seconds; attempts; rotation;}` | true, 5, 2, false |
| names/resolution/openresolv/default.nix:40 | `interface_order='lo lo[0-9]*'` | ADAPTER | `adapters.openresolv.interface_order` | `["lo" "lo[0-9]*"]` |
| names/resolution/openresolv/default.nix:58 | static record metric `-m 1` | ADAPTER | `adapters.openresolv.record.metric` | 1 |
| names/resolution/default.nix:16-18 | no search domains, no `ndots` | PORT | `search = {domains; dots;}` | `[]`, 1 |

#### flavors.network.names.block_lists

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| names/block_lists/stevenblack/default.nix:40,51 | upstream host tables taken whole, no exceptions or additions | PORT | `exceptions` (host names), `additions` (host to address) | `[]`, `{}` |

#### flavors.network.names.discovery

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| names/discovery/avahi/default.nix:140-142 | `publish-domain`, `publish-hinfo`, `publish-workstation` = no | PORT | extend `publications` with `domain`, `hardware_information`, `workstation` | not listed |
| names/discovery/avahi/default.nix:144 | `enable-reflector = no` | PORT | `reflection` | false |
| names/discovery/avahi/default.nix:147-148 | `browse-domains = ""`, `domain-name = local` | PORT | `domains = {name; browsing;}` | "local", `[]` |
| names/discovery/avahi/default.nix:149-150 | `use-ipv4 = yes`, `use-ipv6 = yes` | PORT | `protocols` | both |
| names/discovery/avahi/default.nix:145-151 | no `allow-interfaces`; firewall opening 5353 (:158-164) on every interface | PORT | `interfaces` (also scopes the opening) | `[]` (all) |
| names/discovery/avahi/default.nix:146 | `allow-point-to-point = no` | ADAPTER | `adapters.avahi.point_to_point` | false |
| names/discovery/avahi/default.nix:173 | `mdns4_minimal [NOTFOUND=return]`, IPv4 only | PORT | `lookup = {protocols; scope;}` | v4, "minimal" |

#### flavors.network.protection.firewall

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| protection/firewall/nftables/foreign_code/nftables.conf:6 | strict reverse path filter, `policy drop` | PORT | `reverse_path.filter` (strictness/looseness/absence) | "strictness" |
| protection/firewall/nftables/foreign_code/nftables.conf:10-11 | input `policy drop`, no reject | PORT | `input.policy` (drop/rejection) | "drop" |
| protection/firewall/nftables/foreign_code/nftables.conf:12 | trusted interfaces `{ "lo" }` only | PORT | `interfaces.trusted` (lo always added) | `[]` |
| protection/firewall/nftables/foreign_code/nftables.conf:20 | ICMP echo-request accepted | PORT | `echo_request` (acceptance/refusal) | "acceptance" |
| protection/firewall/nftables/foreign_code/nftables.conf:21 | ICMPv6 all but redirect and type 139 | ADAPTER | `adapters.nftables.icmp_version_6.refusals` | `["nd-redirect" 139]` |
| protection/firewall/nftables/foreign_code/nftables.conf:22 | DHCPv6 client port 546 always open | PORT | `dhcp.client.version_6` | true |
| protection/firewall/nftables/foreign_code/nftables.conf (whole) | no forward and no output chain, forwarded traffic unfiltered | PORT | `forwarding.policy` | "acceptance" |
| protection/firewall/nftables/foreign_code/nftables.conf (whole) | no logging of dropped packets | PORT | `logging.refusals = {presence; rate.per_minute;}` | false |
| src/core/network/default.nix:25-32 | an opening has one port, no range, no source address | PORT | opening `ports = {first; last;}`, `sources` | single port, `[]` (any) |
| protection/firewall/nftables/default.nix:160 | refuses module `ip_tables` | ADAPTER | `adapters.nftables.legacy_tables.refusal` | true |

#### flavors.network.remote.shell

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| remote/shell/openssh/foreign_code/sshd_config:20 | `AuthorizedKeysFile %h/.ssh/authorized_keys ...`: undeclared keys in a home are honoured | PORT | `authorized_keys.home_files` (acceptance/refusal) | "acceptance" |
| remote/shell/openssh/foreign_code/sshd_config:10 | `PermitRootLogin no` | PORT | `login.root` (refusal/key/acceptance) | "refusal" |
| remote/shell/openssh/foreign_code/sshd_config:4 | `KbdInteractiveAuthentication no` | PORT | `login.keyboard_interaction` | "refusal" |
| remote/shell/openssh/foreign_code/sshd_config:3,16 + dropbear/default.nix:248-254 | `GatewayPorts no`, `X11Forwarding no`, TCP and agent forwarding at the openssh default (yes); dropbear has `remote_forwarding` alone | PORT | `forwarding = {local; remote; agent; display;}`, dropbear's `remote_forwarding` moves here | admission, refusal, admission, refusal |
| remote/shell/openssh/foreign_code/sshd_config:2,5,7 | `Ciphers`, `KexAlgorithms`, `Macs` lists | ADAPTER | `adapters.openssh.algorithms = {ciphers; key_exchanges; message_authentication_codes;}` | today's lists |
| remote/shell/openssh/foreign_code/sshd_config:17 | `AddressFamily any`, no `ListenAddress` | PORT | `listen = {addresses; families;}` | `[]`, both |
| remote/shell/openssh/foreign_code/sshd_config:6 | `LogLevel INFO` | ADAPTER | `adapters.openssh.logging.level` | "info" |
| remote/shell/openssh/foreign_code/sshd_config:13 | `StreamLocalBindUnlink yes` | ADAPTER | `adapters.openssh.forwarding.socket_replacement` | true |
| remote/shell/openssh/foreign_code/sshd_config:14,11 | `UseDns no`, `PrintMotd no` | ADAPTER | `adapters.openssh.name_lookup`, `adapters.openssh.message_display` | false, false |
| remote/shell/openssh/foreign_code/sshd_config (absent) | `MaxAuthTries`, `LoginGraceTime`, `MaxStartups`, `AllowUsers` | PORT | `login = {attempts; grace.seconds; accounts;}`, `adapters.openssh.startups` | 6, 120, all, "10:30:100" |
| remote/shell/openssh/foreign_code/sshd_config (absent) + dropbear | no keepalive, no idle timeout | PORT | `keepalive = {interval.seconds; limit;}`, `idle.timeout.seconds` | 0 (off), 3, 0 |
| remote/shell/openssh/default.nix:132, dropbear/default.nix:314 | host key generated as ed25519 | PORT | `host_key.algorithm` | "ed25519" |
| remote/shell/dropbear/default.nix:259-262 | `-s` always: ignores the port setting `login.password` | PORT | honour `login.password` | "refusal" |

#### flavors.network.remote.desktop

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| remote/desktop/sunshine/default.nix:222-236 | TCP 47984/47989/47990/48010, UDP 47998-48010 | ADAPTER | `adapters.sunshine.port.base` (sunshine derives the rest) | 47989 |
| remote/desktop/sunshine/default.nix:238-240,291-293 | openings on every interface | PORT | `interfaces` | `[]` (all) |
| remote/desktop/sunshine/default.nix:192 | no `sunshine.conf`: encoder, origin of the web interface, UPnP, log level set by hand in the web UI | ADAPTER | `adapters.sunshine.web_interface.origin`, `encoder`, `upnp`, `logging.level` | "lan", automatic, false, "info" |
| remote/desktop/sunshine/default.nix:113,128,157 | `sleep 1` polling account, socket and active account | ADAPTER | `adapters.sunshine.polling.interval.seconds` | 1 |

#### flavors.network.time.synchronization

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| time/synchronization/chrony/default.nix:31 | every server written as `pool ... iburst` | PORT | `servers.(server) = {kind; burst;}` (pool/server, initial) | "pool", "initial" |
| time/synchronization/chrony/default.nix:67 | `ntsdumpdir` but no `nts` on any source | PORT | `servers.(server).authentication` (network_time_security/absence) | "absence" |
| time/synchronization/chrony/default.nix:68 | `makestep 1.0 3` | PORT | `step = {threshold.seconds; limit.updates;}` | 1.0, 3 |
| time/synchronization/chrony/default.nix:69 | `rtcsync` | PORT | `hardware_clock.synchronization` | true |
| time/synchronization/chrony/default.nix:64-70 | no `allow`: serves no clients | PORT | `serving.clients` (subnets) | `[]` |

#### flavors.network.tunnels.(tunnel)

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| tunnels/wg_quick/default.nix:126-134 | no `MTU` | PORT | `transmission_unit.maximum` | null (wg-quick: 1420 by route) |
| tunnels/wg_quick/default.nix:126-134 | no `DNS` | PORT | `name_servers` | `[]` |
| tunnels/wg_quick/default.nix:126-134 | no `ListenPort`, so no firewall opening | ADAPTER | `adapters.wg_quick.listen.port` (adds an opening) | null (random) |
| tunnels/wg_quick/default.nix:126-134 | no `FwMark` | ADAPTER | `adapters.wg_quick.firewall_mark` | null |
| tunnels/wg_quick/default.nix:140-141 | endpoint pinned by `dig +short A`, IPv4 only | ADAPTER | `adapters.wg_quick.peers.*.endpoint.families` | `["internet_protocol_version_4"]` |

#### flavors.network.virtual_private_network

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| virtual_private_network/mullvad/default.nix:185 | `mullvad auto-connect set on` | PORT | `connection.start` (automatic/manual) | "automatic" |
| virtual_private_network/mullvad/default.nix:190-192 | `disconnect; sleep 0.1; connect` on every configuration | ADAPTER | `adapters.mullvad.reconnection = {presence; pause.milliseconds;}` | true, 100 |
| virtual_private_network/mullvad/default.nix:175-193 | relay never set (location, provider, ownership): state set by hand survives | ADAPTER | `adapters.mullvad.relay = {location = {country; city; host;}; providers; ownership;}` | null (retain daemon state) |
| virtual_private_network/mullvad/default.nix:175-193 | no obfuscation, multihop, quantum resistance, DAITA | ADAPTER | `adapters.mullvad.tunnel = {obfuscation; multihop.entry; quantum_resistance; daita;}` | null (daemon state) |
| virtual_private_network/mullvad/default.nix:189 | `dns set default` only, no custom servers | PORT | `name_servers` | `[]` (provider servers) |
| virtual_private_network/mullvad/default.nix:182 | key rotated only after a device publication, no rotation interval | ADAPTER | `adapters.mullvad.key.rotation.interval.hours` | null (daemon default) |
| virtual_private_network/mullvad/default.nix:127 | `configuration_retry.seconds = 5` (a let binding, not a setting) | ADAPTER | `adapters.mullvad.configuration.retry.interval.seconds` | 5 |
| virtual_private_network/mullvad/default.nix:115-117 | `sleep 0.5` while no default route | ADAPTER | `adapters.mullvad.route.polling.interval.milliseconds` | 500 |
| virtual_private_network/mullvad/default.nix:121 | `-v` verbosity | ADAPTER | `adapters.mullvad.logging.level` | "debug" (-v) |
| virtual_private_network/mullvad/default.nix:234-239 | `mullvad-exclude` installed, no split tunnel list | ADAPTER | `adapters.mullvad.exclusions.programs` | `[]` |

### security

#### flavors.security.authentication.stack

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/authentication/stack/linux_pam/default.nix:96 | base services `other` (refusal), `su`, `runuser`, `runuser-l`, `passwd`, `chsh`, `chfn` | PORT | `services` | the 7 entries |
| security/authentication/stack/linux_pam/default.nix:228 | `uid >= 1000` is an ordinary account | PORT | `ordinary_account.identifier.minimum` | 1000 |
| security/authentication/stack/linux_pam/default.nix:239 | `yescrypt` password hash | PORT | `password.hash.algorithm` | "yescrypt" |
| security/authentication/stack/linux_pam/default.nix:239 | `nullok` at the password stage | PORT | `password.emptiness` | "acceptance" |
| security/authentication/stack/linux_pam/default.nix:239 | (absent) no pam_pwquality | PORT | `password.quality = {length.minimum; classes.minimum;}` | null |
| security/authentication/stack/linux_pam/default.nix:237 | (absent) no pam_faillock | PORT | `lockout = {attempts; interval.seconds; duration.seconds;}` | null |
| security/authentication/stack/linux_pam/default.nix:237 | (absent) pam_unix failure delay | PORT | `failure.delay.milliseconds` | 2000 |
| security/authentication/stack/linux_pam/default.nix:242 | (absent) no pam_umask | PORT | `session.file_mode_mask` | null |
| security/authentication/stack/linux_pam/default.nix:41,136 | lastlog2 `silent` | ADAPTER | `adapters.linux_pam.login_record.display` | "omission" |
| security/authentication/stack/linux_pam/default.nix:203 | pam_warn on every refusal | ADAPTER | `adapters.linux_pam.refusal.logging` | true |

#### flavors.security.authentication.methods

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/authentication/stack/linux_pam/default.nix:52 | u2f `cue` always on | ADAPTER | `adapters.u2f.cue` | "display" |
| security/authentication/stack/linux_pam/default.nix:50 | (absent) u2f `pinverification`, `userverification` | ADAPTER | `adapters.u2f.verification = {pin; user;}` | null (device default) |
| security/authentication/stack/linux_pam/default.nix:50 | (absent) u2f `origin`, `appid` | ADAPTER | `adapters.u2f.origin` | null (`pam://<host>`) |
| security/authentication/stack/linux_pam/default.nix:50 | (absent) u2f `nouserok` | ADAPTER | `adapters.u2f.unregistered_account` | "refusal" |
| security/authentication/methods/u2f/default.nix:12 | key file `/etc/u2f_keys` | ADAPTER | `adapters.u2f.key_file` | "/etc/u2f_keys" |
| security/authentication/methods/u2f/default.nix:59 | device group `plugdev` | ADAPTER | `adapters.u2f.device_group` | "plugdev" |
| security/authentication/stack/linux_pam/default.nix:54-61 | (absent) yubico `urllist`, API key, `authfile`: client mode always asks YubiCloud | ADAPTER | `adapters.yubico.verification.servers`, `adapters.yubico.key_file` | `[]`, null |

#### flavors.security.authorization

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/authorization/polkit/rules/default.nix:38 | `AUTH_SELF`, never `_RETAIN` | PORT | `confirmation.retention.minutes` | 0 |
| security/authorization/polkit/rules/default.nix:38 | confirmation always by self, never admin | PORT | `confirmation.identity` | "self" |
| security/authorization/polkit/rules/default.nix:61-64 | governed actions refused, only `root` exempt | PORT | `refusal.exemption.accounts` | `["root"]` |
| security/authorization/polkit/actions/default.nix:14-58 | table from resource and action to polkit action ids | ADAPTER | `adapters.polkit.actions` | today's table |
| security/authorization/polkit/actions/default.nix:59-62 | endpoint `hypervisor` to libvirt actions | ADAPTER | `adapters.polkit.endpoints` | today's table |
| security/authorization/polkit/default.nix:41-45 | ACL read=`rX`, write=`w`, execute=`x` | ADAPTER | `adapters.polkit.file_tree.permissions` | as today |
| security/authorization/polkit/trees/default.nix:30 | default ACL entries on directories | ADAPTER | `adapters.polkit.file_tree.inheritance` | "default_entries" |
| security/authorization/polkit/default.nix:263 | tree owner falls back to `root` | PORT | `file_tree.owner.account` | "root" |
| security/authorization/polkit/default.nix:92 | polkitd `--no-debug` | ADAPTER | `adapters.polkit.logging.level` | "normal" |

#### flavors.security.privilege_elevation

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/privilege_elevation/sudo/default.nix:7-11 | groups `wheel`, `sudo_conjunction`, `sudo_passage` | ADAPTER | `adapters.sudo.groups = {confirmation; conjunction; passage;}` | as today |
| security/privilege_elevation/sudo/default.nix:12 | PAM service `sudo-conjunction` | ADAPTER | `adapters.sudo.conjunction.service` | "sudo-conjunction" |
| security/privilege_elevation/sudo/default.nix:28 | `lecture = never` | ADAPTER | `adapters.sudo.lecture` | "never" |
| security/privilege_elevation/sudo/default.nix:30-31 | `env_keep` TERMINFO_DIRS, TERMINFO | PORT | `variables.retention` | both |
| security/privilege_elevation/sudo/default.nix:33-61 | rules: all `ALL` with `SETENV`, passage `NOPASSWD` | ADAPTER | `adapters.sudo.rules` | the 4 rules |
| security/privilege_elevation/sudo/default.nix:78-79 | run as `(ALL:ALL)` on `ALL` | PORT | `target = {accounts; groups;}` | `["ALL"]` |
| security/privilege_elevation/sudo/default.nix:28 | (absent) `timestamp_timeout` | PORT | `confirmation.retention.minutes` | 5 |
| security/privilege_elevation/sudo/default.nix:28 | (absent) `passwd_tries` | PORT | `confirmation.attempts` | 3 |
| security/privilege_elevation/sudo/default.nix:28 | (absent) `passwd_timeout` | ADAPTER | `adapters.sudo.prompt.timeout.minutes` | 5 |
| security/privilege_elevation/sudo/default.nix:28 | (absent) `timestamp_type` | ADAPTER | `adapters.sudo.timestamp.scope` | "terminal" |
| security/privilege_elevation/sudo/default.nix:28 | (absent) `secure_path` | PORT | `search_directories` | null |
| security/privilege_elevation/sudo/default.nix:28 | (absent) `logfile`, `log_output` | ADAPTER | `adapters.sudo.logging = {file; output;}` | null |
| security/privilege_elevation/sudo/default.nix:28 | (absent) `use_pty` | ADAPTER | `adapters.sudo.pseudo_terminal` | true |

#### flavors.security.keyring

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/keyring/gnome_keyring/default.nix:17-21 | phases authentication, credential change, session | PORT | `phases` | all three |
| security/authentication/stack/linux_pam/default.nix:76 | `auto_start` of the daemon | PORT | `daemon.start` | "automatic" |
| security/keyring/gnome_keyring/default.nix:22-31,66 | gcr SSH agent always started | PORT | `agents` | `["ssh"]` |
| security/keyring/gnome_keyring/default.nix:84 | `cap_ipc_lock` | ADAPTER | `adapters.gnome_keyring.memory.locking` | true |
| security/keyring/gnome_keyring/default.nix:22 | (absent) `--components` | ADAPTER | `adapters.gnome_keyring.components` | null (secrets, pkcs11) |

#### flavors.security.certificate_authorities

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/certificate_authorities/cacert/default.nix:5-9 | bundle paths (3) | PORT | `bundle.paths` | the 3 paths |
| security/certificate_authorities/cacert/default.nix:18 | (absent) no additional authorities | PORT | `additions` (certificate files) | `[]` |
| security/certificate_authorities/cacert/default.nix:25 | trust source `/etc/ssl/trust-source` | ADAPTER | `adapters.cacert.trust_source.path` | "/etc/ssl/trust-source" |

#### flavors.security.realtime_priority

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/realtime_priority/rtkit/default.nix:62 | (absent) `--scheduling-policy` | PORT | `scheduling_policy` | "round_robin" |
| security/realtime_priority/rtkit/default.nix:62 | (absent) `--min-nice-level` | PORT | `niceness.minimum` | -15 |
| security/realtime_priority/rtkit/default.nix:62 | (absent) actions burst 20 s, 25 | ADAPTER | `adapters.rtkit.burst = {interval.seconds; capacity;}` | 20, 25 |
| security/realtime_priority/rtkit/default.nix:62 | (absent) canary 5000/10000 ms | ADAPTER | `adapters.rtkit.canary = {cheep.milliseconds; watchdog.milliseconds;}` | 5000, 10000 |
| security/realtime_priority/rtkit/default.nix:54 | daemon priority ceiling + 1 | ADAPTER | `adapters.rtkit.daemon.priority` | null (ceiling + 1) |

#### flavors.security.secrets

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/secrets/sops/default.nix:29 | directory `/run/secrets` | PORT | `directory` | "/run/secrets" |
| security/secrets/sops/default.nix:70 | machine secrets owned `0:0` | PORT | `machine_owner` | "0:0" |
| security/secrets/sops/decryption.sh:12 | `umask 0277` | ADAPTER | `adapters.sops.file_mode_mask` | "0277" |
| security/secrets/sops/key_setup.sh:3 | SSH key `$HOME/.ssh/id_ed25519` | ADAPTER | `adapters.sops.account_key.source` | "~/.ssh/id_ed25519" |
| security/secrets/sops/key_setup.sh:2-4 | age key `$HOME/.config/sops/age/keys.txt` | ADAPTER | `adapters.sops.account_key.destination` | "~/.config/sops/age/keys.txt" |
| security/secrets/sops/provisioning.sh:4 | existing destination never replaced | ADAPTER | `adapters.sops.provisions.*.replacement` | "never" |
| security/secrets/sops/provisioning.sh:18 | fallback always `cymenixos card decryption` | ADAPTER | `adapters.sops.provisioning.fallback` | "card" |

#### flavors.security.tokens.hardware_token

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/tokens/hardware_token/yubikey/default.nix:34 | touch notification through libnotify | PORT | `touch.notification` | "desktop" |
| security/tokens/hardware_token/yubikey/default.nix:36 | SSH touch detection off (`NOSSH=1`) | ADAPTER | `adapters.yubikey.touch_detection.sources` | `["gpg" "u2f"]` |
| security/tokens/hardware_token/yubikey/default.nix:35 | detector socket on | ADAPTER | `adapters.yubikey.touch_detection.socket` | true |
| security/tokens/hardware_token/yubikey/default.nix:37 | detector not verbose | ADAPTER | `adapters.yubikey.touch_detection.logging.level` | "normal" |
| security/tokens/hardware_token/yubikey/default.nix:58 | detector only in the graphical session | ADAPTER | `adapters.yubikey.touch_detection.session` | "graphical_session" |
| security/tokens/hardware_token/yubikey/default.nix:66-73 | always installs yubioath-flutter, piv-tool, gnupg and others | ADAPTER | `adapters.yubikey.applications` | the 6 packages |

#### flavors.security.tokens.smart_card

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/tokens/smart_card/pcscd/default.nix:11 | only the `ccid` driver | PORT | `drivers` | `["ccid"]` |
| security/tokens/smart_card/pcscd/default.nix:16 | scdaemon `disable-ccid` | ADAPTER | `adapters.pcscd.card_daemon.reader_access` | "pcsc" |
| security/tokens/smart_card/pcscd/default.nix:17 | scdaemon `pcsc-shared` | ADAPTER | `adapters.pcscd.card_daemon.sharing` | "shared" |
| security/tokens/smart_card/pcscd/default.nix:15 | (absent) scdaemon `card-timeout` | PORT | `card.timeout.seconds` | null |
| security/tokens/smart_card/pcscd/default.nix:13 | (absent) pcscd log level, `--auto-exit` | ADAPTER | `adapters.pcscd.logging.level`, `adapters.pcscd.idle_exit` | null, false |

#### flavors.security.trusted_platform_module

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| security/trusted_platform_module/tpm2_tss/default.nix:9, foreign_code/fapi-config.json:6 | TCTI `device:/dev/tpmrm0` | PORT | `device.path` | "/dev/tpmrm0" |
| security/trusted_platform_module/tpm2_tss/foreign_code/fapi-config.json:2 | profile `P_ECCP256SHA256` | ADAPTER | `adapters.tpm2_tss.profile` | "P_ECCP256SHA256" |
| security/trusted_platform_module/tpm2_tss/foreign_code/fapi-config.json:4-5, default.nix:40 | keystore paths, account and system | ADAPTER | `adapters.tpm2_tss.keystore = {account.path; system.path;}` | as today |
| security/trusted_platform_module/tpm2_tss/foreign_code/fapi-config.json:7 | `system_pcrs: []` | ADAPTER | `adapters.tpm2_tss.platform_configuration_registers` | `[]` |
| security/trusted_platform_module/tpm2_tss/foreign_code/fapi-config.json:10 | IMA log path | ADAPTER | `adapters.tpm2_tss.measurement_log.path` | as today |

### display, appearance, input, region

Not counted here: idle, lock, DPMS, gamma and scale live in `session/desktop` (out of scope);
portal backends and preferences are already settings of the adapter `xdg_desktop_portal`
(candidate: move `preferences` up to the port `flavors.display.portals`); cursor and icons are
already exposed.

#### flavors.display.fonts

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| display/fonts/fontconfig/default.nix:60 | every `conf.d` file of fontconfig linked: 10-hinting-slight | PORT | `rendering.hinting.style` | "slight" |
| display/fonts/fontconfig/default.nix:60 | 10-yes-antialias | PORT | `rendering.antialiasing` | true |
| display/fonts/fontconfig/default.nix:60 | 10-sub-pixel-none | PORT | `rendering.subpixel.order` | "none" |
| display/fonts/fontconfig/default.nix:60 | 11-lcdfilter-default | PORT | `rendering.subpixel.filter` | "default" |
| display/fonts/fontconfig/default.nix:60 | 70-no-bitmaps-except-emoji | PORT | `bitmaps` | "emoji_only" |
| display/fonts/fontconfig/default.nix:60, foreign_code/fonts.conf:8 | 50-user.conf honours each account's fontconfig | PORT | `account_configuration` | true |

#### flavors.display.manager

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| display/manager/greetd/default.nix:36 | `tuigreet --time` | ADAPTER | `adapters.greetd.greeter.clock` | true |
| display/manager/greetd/default.nix:37 | `--remember` | PORT | `memory.account` | true |
| display/manager/greetd/default.nix:38 | `--remember-session` | PORT | `memory.session` | true |
| display/manager/sddm/default.nix:136 | `DefaultSession = ""` | PORT | `default_session` | null |
| display/manager/sddm/default.nix:140 | `Numlock = none` | ADAPTER | `adapters.sddm.keyboard.numeric_lock` | "none" |
| display/manager/sddm/default.nix:125 | weston `enable-tap = true` | ADAPTER | `adapters.sddm.pointer.tapping` (better: read `flavors.input.pointer`) | true |
| display/manager/sddm/default.nix:126 | weston `left-handed = false` | ADAPTER | `adapters.sddm.pointer.handedness` | "right_hand" |
| display/manager/sddm/default.nix:130 | greeter compositor weston | ADAPTER | `adapters.sddm.compositor.package` | weston |
| display/manager/sddm/default.nix:131 | `--shell=kiosk` | ADAPTER | `adapters.sddm.compositor.shell` | "kiosk" |
| display/manager/sddm/default.nix:150 | `MaximumUid = 30000` | ADAPTER | `adapters.sddm.accounts.identifiers = {minimum; maximum;}` | 1000, 30000 |

#### flavors.display.sessions

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| display/sessions/hyprland/default.nix:70 | `cap_sys_nice+ep` | ADAPTER | `adapters.hyprland.capabilities` | `["cap_sys_nice"]` |
| display/sessions/hyprland/default.nix:79 | xwayland always installed | ADAPTER | `adapters.hyprland.xwayland` (option of a derivation) | xwayland |
| display/sessions/hyprland/default.nix:17 | desktop entry `Name=Hyprland` | ADAPTER | `adapters.hyprland.session_entry.name` | "Hyprland" |

#### flavors.display.settings

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| display/settings/dconf/default.nix:38 | `user-db:user`: accounts override, nothing locked | ADAPTER | `adapters.dconf.user_database` | "user" |

#### flavors.appearance.fonts

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| appearance/fonts/fontconfig/default.nix:24-31 | text fills sans-serif and serif, monospace fills monospace, symbols fill emoji | PORT | `generic_families = {text; monospace; symbols;}` | as today |
| appearance/fonts/text/iosevka_nerd_font/default.nix:8 | family "Iosevka Nerd Font" | ADAPTER | `adapters.iosevka_nerd_font.family` | as today |
| appearance/fonts/monospace/iosevka_nerd_font/default.nix:8 | family "Iosevka Nerd Font Mono" | ADAPTER | `adapters.iosevka_nerd_font.family` | as today |
| appearance/fonts/symbols/noto_color_emoji/default.nix:8 | family "Noto Color Emoji" | ADAPTER | `adapters.noto_color_emoji.family` | as today |

#### flavors.appearance.theme

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| appearance/theme/catppuccin/default.nix:173-180 | palette roles from fixed Catppuccin colors | ADAPTER | `adapters.catppuccin.palette.{background,foreground,selection,border,shadow,subtext,highlight}` | base, text, surface0, surface1, crust, subtext1, rosewater |
| appearance/theme/catppuccin/default.nix:181-185 | states | ADAPTER | `adapters.catppuccin.palette.states.{error,success,warning}` | red, green, yellow |
| appearance/theme/catppuccin/default.nix:162-194 | terminal colors | ADAPTER | `adapters.catppuccin.palette.terminal.colors.{regular,bright}.(color)` | as today |
| appearance/theme/catppuccin/default.nix:195-198 | terminal borders | ADAPTER | `adapters.catppuccin.palette.terminal.borders.{focus,rest}` | lavender, overlay0 |
| appearance/theme/catppuccin/default.nix:199-202 | terminal tabs | ADAPTER | `adapters.catppuccin.palette.terminal.tabs.{focus,rest}` | mauve, mantle |
| appearance/theme/catppuccin/default.nix:203-207 | terminal marks | ADAPTER | `adapters.catppuccin.palette.terminal.marks` | lavender, mauve, sapphire |

#### flavors.appearance.toolkits

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| appearance/toolkits/gtk/default.nix:174 | `dark_mode` without a theme | PORT | `fallback_mode` | "dark_mode" |
| appearance/toolkits/gtk, qt (absent) | text scaling factor | PORT | `scaling.text` | 1.0 |
| appearance/toolkits/gtk (absent) | `enable-animations` | PORT | `animations` | true |
| appearance/toolkits/gtk/default.nix:109-112 | `GDK_BACKEND` | ADAPTER | `adapters.gtk.backends.{wayland,x11}` | as today |
| appearance/toolkits/gtk/default.nix:210-213 | `prefer-dark` / `default` | ADAPTER | `adapters.gtk.color_schemes.{dark_mode,light_mode}` | as today |
| appearance/toolkits/gtk/foreign_code/gtk.css:1-27, default.nix:203-209 | libadwaita colors always written for gtk 3 and 4 | ADAPTER | `adapters.gtk.stylesheet` (null disables) | the template |
| appearance/toolkits/qt/default.nix:25 | `QT_QPA_PLATFORMTHEME=qt5ct` | ADAPTER | `adapters.qt.platform_theme` | "qt5ct" |
| appearance/toolkits/qt/default.nix:26,69 | style kvantum | ADAPTER | `adapters.qt.style` | "kvantum" |
| appearance/toolkits/qt/default.nix:67-71 | no Kvantum theme written | ADAPTER | `adapters.qt.kvantum.theme` | null |
| appearance/toolkits/qt/default.nix:27 | `QT_WAYLAND_DISABLE_WINDOWDECORATION=1` | ADAPTER | `adapters.qt.window_decoration` | "compositor" |
| appearance/toolkits/qt/default.nix:28 | `QT_AUTO_SCREEN_SCALE_FACTOR=1` | ADAPTER | `adapters.qt.scaling.detection` | true |
| appearance/toolkits/qt/default.nix:20-23 | `QT_QPA_PLATFORM` | ADAPTER | `adapters.qt.platforms.{wayland,x11}` | as today |

#### flavors.input.keyboard

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| input/keyboard/xkb/default.nix:26-30 | `XKB_DEFAULT_MODEL` never set | PORT | `model` | null (pc105) |

#### flavors.input.pointer

Today only `acceleration` and `scrolling`; every other libinput behaviour is the tool default, for
every device alike (a `touchpad`/`mouse` level would let them differ).

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| input/pointer/default.nix:26 | tap to click off | PORT | `tapping` | false |
| input/pointer/default.nix:27 | speed 0 | PORT | `acceleration = {profile; speed;}` | 0.0 |
| input/pointer/default.nix:26 | right handed | PORT | `handedness` | "right_hand" |
| input/pointer/default.nix:26 | disable while typing | PORT | `typing.suppression` | true |
| input/pointer/default.nix:26 | middle button emulation off | PORT | `middle_button.emulation` | false |
| input/pointer/default.nix:28 | two finger scrolling | PORT | `scrolling = {direction; method;}` | "two_finger" |
| input/pointer/default.nix:26 | click by button areas | PORT | `click.method` | "button_areas" |

#### flavors.region

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| region/glibc/default.nix:28-37 | `LC_COLLATE` = language | PORT | `formats.collation` | null (language) |
| region/glibc/default.nix:28-37 | `LC_ADDRESS` = language | PORT | `formats.address` | null |
| region/glibc/default.nix:28-37 | `LC_TELEPHONE` = language | PORT | `formats.telephone` | null |
| region/glibc/default.nix:28-37 | `LC_NAME` = language | PORT | `formats.names` | null |
| region/glibc/default.nix:80-84 | `LANGUAGE` never set | PORT | `fallback_languages` | `[]` |

### audio, identity, package store, services, virtualization

Sample rate and quantum live in `session/audio/pipewire` (out of scope). Restart policy of every
service is not declarable: the only value is `startup/init/runit/default.nix:88`
(`restart_delay.seconds = 5`); it belongs on the service structure of `flavors.startup.init` as
`restart = {delay.seconds; limit;}` (out of scope, not counted).

#### flavors.audio.server

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| audio/server/pipewire/default.nix:4 | package fixed (siblings expose `package`) | ADAPTER | `adapters.pipewire.package` | pipewire |

#### flavors.audio.speech_synthesizer

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| audio/speech_synthesizer/speech_dispatcher/default.nix:31-33 | `--timeout 0` | ADAPTER | `adapters.speech_dispatcher.inactivity.seconds` | 0 |
| audio/speech_synthesizer/speech_dispatcher/default.nix:45-48 | `/etc/speech-dispatcher` copied from the package | PORT | `voice = {language; rate; pitch; volume;}` | null (package config) |
| audio/speech_synthesizer/speech_dispatcher/default.nix:45-48 | output module from package config | ADAPTER | `adapters.speech_dispatcher.module` | "espeak-ng" |

#### flavors.identity.console

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| identity/console/kbd/xkb_keymap/default.nix:12 | `-model pc104` | PORT | `keyboard.model` | "pc104" |
| identity/console/kbd/xkb_keymap/default.nix:13 | `-variant ""` | PORT | `keyboard.variant` | "" |
| identity/console/kbd/xkb_keymap/default.nix:12 | `-option terminate:ctrl_alt_bksp` | PORT | `keyboard.options` | as today |
| identity/console/kbd/default.nix:57 | only `KEYMAP`, no console font | PORT | `font.name` | null |

#### flavors.identity.host_name

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| identity/host_name/linux/default.nix:23 | `127.0.0.2 <name>` | PORT | `address` | "127.0.0.2" |
| identity/host_name/linux/default.nix:20-24 | no domain, no fully qualified name | PORT | `domain` | null |

#### flavors.identity.locale

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| identity/locale/glibc/default.nix:6-19,33-37 | every `LC_*` forced to `language_tag` | PORT | `categories = {address; collation; ...; time;}` | each null (language) |
| identity/locale/glibc/default.nix:48 | full `glibcLocales` always installed | ADAPTER | `adapters.glibc.locales` | null (all) |

#### flavors.package_store

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| package_store/nix/default.nix:119-120,189-190 | `cache.nixos.org` and its key always prepended | PORT | defaults of the existing `substituters`, `public_keys` | the cache and key |
| package_store/nix/default.nix:179 | `cores = 0` | PORT | `build.cores` | 0 |
| package_store/nix/default.nix:185 | `max-jobs = auto` | PORT | `build.jobs` | null (auto) |
| package_store/nix/default.nix:186 | `require-sigs = true` | PORT | `signatures` | "requirement" |
| package_store/nix/default.nix:187 | `sandbox = true` | PORT | `build.sandbox` | true |
| package_store/nix/default.nix:188 | `sandbox-fallback = false` | ADAPTER | `adapters.nix.sandbox.fallback` | false |
| package_store/nix/default.nix:159,178 | no `builders` line | PORT | `build.machines` | `[]` |
| package_store/nix/default.nix:206-233 | no garbage collection task | PORT | `collection = {time = {hour; minute;}; age.days;}` | null |
| package_store/nix/default.nix:174-192 | (absent) `min-free`, `max-free` | ADAPTER | `adapters.nix.free_space = {minimum.gigabytes; maximum.gigabytes;}` | null |
| package_store/nix/default.nix:174-192 | (absent) `fallback`, `connect-timeout` | ADAPTER | `adapters.nix.substitution = {fallback; timeout.seconds;}` | false, 0 |
| package_store/nix/default.nix:44-52 | allowed and trusted users only root and two groups | ADAPTER | `adapters.nix.accounts = {allowed; trusted;}` | `[]` (added) |
| package_store/nix/default.nix:111,213 | `nix` package fixed | ADAPTER | `adapters.nix.package` | nix |

#### flavors.services.message_bus

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| services/message_bus/dbus/default.nix:26 | `dbus` package fixed | ADAPTER | `adapters.dbus.package` | dbus |
| services/message_bus/dbus/foreign_code/system.conf:4-27 | (absent) no `<limit>` | PORT | `limits = {connections; replies;}` | null |

#### flavors.services.task_scheduler

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| services/task_scheduler/default.nix:13-17 | time is hour and minute only | PORT | `tasks.(task).time = {weekdays; days; months;}` | `[]` (every) |
| services/task_scheduler/snooze/default.nix:16 | period `1h` or `1d` | PORT | `tasks.(task).time.period.minutes` | null (60 or 1440) |
| services/task_scheduler/snooze/default.nix:11,47-48,71 | stamps in `/run`, missed runs never caught up | PORT | `tasks.(task).time.recovery` | false |

#### flavors.virtualization.android

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| virtualization/android/waydroid/container_start.sh:13 | image needs a manual `waydroid init` | PORT | `image.variant` (vanilla/google_applications) | null (manual) |
| virtualization/android/waydroid/container_start.sh:15-17 | `persist.waydroid.multi_windows` not settable | PORT | `display.windows` | "single" |
| virtualization/android/waydroid/default.nix:80 | bridge `waydroid0`, tool subnet | ADAPTER | `adapters.waydroid.network = {bridge; subnet;}` | "waydroid0", "192.168.240.0/24" |
| virtualization/android/waydroid/foreign_code/waydroid.conf:1-9 | binder `aidl2`, `hidl` | ADAPTER | `adapters.waydroid.binder = {protocol; hardware_protocol;}` | as today |

#### flavors.virtualization.containers

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| virtualization/containers/default.nix:69-73 | `system prune --force`, never `--all` | PORT | `pruning.images` (dangling/all) | "dangling" |
| virtualization/containers/default.nix:69-73 | never `--volumes` | PORT | `pruning.volumes` | "retention" |
| virtualization/containers/default.nix:69-73 | never `--filter until=` | PORT | `pruning.age.hours` | null |
| virtualization/containers/docker/default.nix:26-29 | data root `/var/lib/docker`, driver tool default | PORT | `storage = {driver; path;}` | null (overlay2) |
| virtualization/containers/podman/default.nix:158-173 | no `storage.conf` | PORT | `storage = {driver; path;}` | null (overlay) |
| virtualization/containers/docker/foreign_code/daemon.json:1-6 | no `bip`, no address pools; `docker0` never handed to the firewall as bridge | PORT | `network = {bridge; subnets;}` | null (docker0, 172.17.0.0/16) |
| virtualization/containers/podman/foreign_code/podman.json:9,11-17 | `podman0`, `10.88.0.0/16`, gateway `10.88.0.1`, IPv6 off | PORT | `network = {bridge; subnets = [{address; gateway;}];}` | as today |
| virtualization/containers/podman/foreign_code/podman.json:2 | `dns_enabled = true` | PORT | `network.name_resolution` | true |
| virtualization/containers/docker/foreign_code/daemon.json:4 | `live-restore = true` | ADAPTER | `adapters.docker.restoration` | true |
| virtualization/containers/docker/foreign_code/daemon.json:5 | `log-driver = json-file` | ADAPTER | `adapters.docker.logging.driver` | "json-file" |
| virtualization/containers/docker/foreign_code/daemon.json:5 | no `log-opts`: logs unbounded | PORT | `logging.size.megabytes` | null |
| virtualization/containers/docker/foreign_code/daemon.json, podman/default.nix:155-157 | no registry mirrors | PORT | `registries.mirrors` | `[]` |
| virtualization/containers/podman/default.nix:162-163 | `policy.json` `insecureAcceptAnything` | ADAPTER | `adapters.podman.signatures` | "acceptance" |
| virtualization/containers/podman/default.nix:170-171 | short-name aliases fixed | ADAPTER | `adapters.podman.registries.aliases` | the package list |
| virtualization/containers/podman/default.nix:58-59 | `system service --time 0` | ADAPTER | `adapters.podman.service.inactivity.seconds` | 0 |

#### flavors.virtualization.hardware

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| virtualization/hardware/qemu/default.nix:28-32 | initramfs modules `virtio_pci`, `virtio_blk`, `ata_piix` | ADAPTER | `adapters.qemu.modules = {start; demand;}` | as today |
| virtualization/hardware/qemu/default.nix:26-37 | no guest agent | ADAPTER | `adapters.qemu.agent` | false |

#### flavors.virtualization.hypervisor

| Location | Hardwired | Kind | Proposed setting | Default |
|---|---|---|---|---|
| virtualization/hypervisor/libvirt/default.nix:177, definitions.sh:3-10 | `virbr0`; package default network copied once, never updated, autostart link not copied | PORT | `networks.(network) = {bridge; subnet; start;}` | default/virbr0/192.168.122.0/24 |
| virtualization/hypervisor/default.nix:29-33 | guests cannot be declared | PORT | `guests.definitions` | `[]` |
| virtualization/hypervisor/default.nix:102-105 | storage pools cannot be declared | PORT | `storage.pools` | `[]` |
| virtualization/hypervisor/libvirt/default.nix:166-171 | no guest shutdown on host stop | PORT | `guests.shutdown = {action; timeout.seconds;}` | null |
| virtualization/hypervisor/libvirt/default.nix:168-169 | monolithic libvirtd + virtlogd | ADAPTER | `adapters.libvirt.daemons` | "monolith" |
| virtualization/hypervisor/libvirt/foreign_code/libvirtd.conf:1-2 | `auth_unix_ro`, `auth_unix_rw` = polkit | ADAPTER | `adapters.libvirt.authentication = {reading; writing;}` | "polkit" |
| virtualization/hypervisor/libvirt/foreign_code/qemu.conf:5 | `namespaces = []` | ADAPTER | `adapters.libvirt.emulator.namespaces` | `[]` |
| virtualization/hypervisor/libvirt/foreign_code/qemu.conf:1-5 | (absent) `vnc_listen`, `spice_listen` | ADAPTER | `adapters.libvirt.emulator.graphics.address` | "127.0.0.1" |
| virtualization/hypervisor/libvirt/foreign_code/libvirtd.conf:1-2 | (absent) log level | ADAPTER | `adapters.libvirt.logging.level` | null |

### Overlaps to resolve

- `region/glibc` and `identity/locale/glibc` both force `LC_*` categories to the language; one
  `formats`/`categories` structure should serve both.
- `display/manager/sddm` hardwires greeter keyboard and pointer instead of reading
  `flavors.input.keyboard` and `flavors.input.pointer`.
- `dropbear` ignores `login.password`, `udhcpc` ignores `managed_device_kinds`: settings exist
  but an adapter does not honour them.
- Confirmation retention differs silently: sudo retains 5 min, polkit retains none.

### Counts

| Area | Items |
|---|---|
| network | 79 |
| security | 75 |
| display, appearance, input, region | 55 |
| audio, identity, package store, services, virtualization | 59 |
| total | 268 |

## Inventory of hardwired machine behaviour: system, platform/linux, flavors startup/base/hardware

Scope: `src/adapter/system/**`, the parts of `src/adapter/platform/linux/**` that decide machine
behaviour (grub_menu, grub_core_image, memory_start, file_system_declarations, volume_growth,
boot_menu; emulation excluded), `src/adapter/flavors/{startup,base,hardware}/**`. One item in
`src/core/storage` is listed because every storage adapter consumes it.

Columns: write, hardwired value, PORT or ADAPTER, proposed path, default that retains today.
Paths follow docs/STYLE.md: nouns, nested by concept, durations as `{ seconds }` or
`{ milliseconds }` structures as `retry` already does. A port below `flavors` is written with
`flavors.(flavor).`. Adapter settings live below `<port>.adapters.<adapter>`.
Priority: H high, M medium, L low.

### system.storage.unlocking.endpoint (port) / dropbear (adapter)

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 1 | H | unlocking/endpoint/dropbear/default.nix:135-143 | network on every wired interface, DHCP only, wireless skipped | PORT | `system.storage.unlocking.endpoint.network.interfaces` (list of hardware addresses, empty = every wired one) | `[ ]` |
| 2 | H | dropbear:142 | address only by DHCP lease | PORT | `system.storage.unlocking.endpoint.network.address` (option of `{ address; prefix; gateway; }`, null = DHCP) | `null` |
| 3 | M | dropbear:142 | `udhcpc -t 5 -n` (5 lease requests, then give up) | ADAPTER | `...endpoint.adapters.dropbear.lease.requests` | `5` |
| 4 | H | dropbear:29, 73, 242, 257 | 8 sealing slots in the TPM | PORT | `system.storage.unlocking.endpoint.sealing.slots` (nest today's flat `sealing_index` as `sealing.index`) | `8`, index `20709376` |
| 5 | H | dropbear:62, 82, 93, 249; grub_menu/verification:40 | PCR selection `sha256:4,9` | PORT | `system.storage.unlocking.endpoint.sealing.platform_configuration_registers` (needs grub_menu/measurement to predict the chosen registers; until then the enumeration admits only `[4 9]`) | `[ 4 9 ]` |
| 6 | H | dropbear:101-107, 33-53 | no released host key on a firmware start: write CymenixOSBootNext and `reboot -f` through GRUB | PORT | `system.storage.unlocking.endpoint.sealing.absence` enum `restart`, `omission` | `"restart"` |
| 7 | M | dropbear:252, 94 | NV attributes `ownerwrite\|policyread\|read_stclear` and `nvreadlock` after release | ADAPTER | `...adapters.dropbear.sealing.read_lock` enum `lock`, `omission` | `"lock"` |
| 8 | M | dropbear:154 | `tcpsvd -E 0` listens on every address | ADAPTER | `...adapters.dropbear.listen.address` | `"0"` |
| 9 | M | dropbear:154 | `dropbear -s -j -k` (no password login, no forwarding) | ADAPTER | `...adapters.dropbear.forwarding` enum `refusal`, `acceptance`; `...adapters.dropbear.passwords` enum `refusal`, `acceptance` | `"refusal"`, `"refusal"` |
| 10 | M | dropbear:292 | authorized keys get a full shell, no forced command | PORT | `system.storage.unlocking.endpoint.session.command` enum `shell`, `unlock` | `"shell"` |
| 11 | L | dropbear:112, 275 | host key type ed25519 | ADAPTER | `...adapters.dropbear.host_key.algorithm` (nest flat `host_key_source`, `host_key_store` into `host_key = { source; store; algorithm; }`) | `"ed25519"` |

### system.storage.unlocking (port) / cryptsetup (adapter)

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 12 | H | cryptsetup/default.nix:125-139, 164, 380, 417 | key derivation of luksFormat and reencrypt: argon2 memory 32 KiB, 1 thread, 4 iterations; pbkdf2 1000 iterations | ADAPTER | `system.storage.unlocking.adapters.cryptsetup.format.key.derivation = { algorithm; memory.kibibytes; threads; iterations; }` (today `derivation` is the algorithm alone) | `argon2id`, `32`, `1`, `4` (`1000` for pbkdf2) |
| 13 | M | cryptsetup:166-169, 177-181 | passphrase slots take cryptsetup's benchmark cost, no stated cost | ADAPTER | `...adapters.cryptsetup.passphrase.derivation = { memory.kibibytes; threads; time.milliseconds; }` (null = benchmark) | `null` |
| 14 | H | cryptsetup:818-819 | 3 passphrase prompts, then the unlock step ends with an error | PORT | `system.storage.unlocking.prompt.attempts` | `3` |
| 15 | M | cryptsetup:731-742 | card wait 120 polls of 0.5 s (60 s) | ADAPTER | `...adapters.cryptsetup.cards.wait = { interval.milliseconds; time_bound.milliseconds; }` | `500`, `60000` |
| 16 | M | cryptsetup:956-960, 975 | firewire_core, firewire_ohci, firewire_sbp2 always refused | ADAPTER | `...adapters.cryptsetup.modules.refusals` | the three modules |
| 17 | L | cryptsetup:106-111, 993 | card modules usbhid, hid_generic, xhci_pci, ehci_pci in the initramfs | ADAPTER | `...adapters.cryptsetup.cards.modules` | the four modules |
| 18 | L | cryptsetup:640 | `--disable-keyring` on every open | ADAPTER | `...adapters.cryptsetup.keyring` enum `refusal`, `use` | `"refusal"` |
| 19 | L | cryptsetup:124, 381, 418 | LUKS header room 32 MiB for reencrypt | ADAPTER | `...adapters.cryptsetup.format.header.size` | `"32M"` |
| 20 | L | cryptsetup:738, 761, 822, 846 | console texts ("Plug a card...", "Touch the card...", "Enter passphrase for...") | ADAPTER | `...adapters.cryptsetup.prompt.texts = { card; touch; passphrase; }` | today's texts |

Style fixes in the same port: `cipher_modules` and `discard_requests` are flat; nest as
`modules.ciphers` and `discard.requests`.

### system.storage (port) and its subpools, file systems, volumes

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 21 | H | src/core/storage/default.nix:294-297, used by lvm:317/343, zfs:297, squashfs:21, iso9660:21, cryptsetup:98 | wait for a block device: every 250 ms, at most 15 s | PORT | `system.storage.devices.retry = { interval.milliseconds; time_bound.milliseconds; }` | `250`, `15000` |
| 22 | H | subpool/zfs/default.nix:153-155 | pool created with `ashift=12`, `compression=zstd`, `acltype=posixacl`, `xattr=sa`, `atime=off`, `mountpoint=none`, `canmount=off` | ADAPTER | `system.storage.pools.(pool).partitions.(partition).subpool.adapters.zfs.properties = { pool = { ashift = "12"; }; file_system = { compression = "zstd"; acltype = "posixacl"; xattr = "sa"; atime = "off"; }; }` (maps of the tool's own keys) | today's values |
| 23 | M | subpool/zfs:198 | datasets created with no properties beyond `mountpoint=legacy` | PORT | `...subpool.volumes.(volume).properties` (map, read by zfs, refused by lvm) | `{ }` |
| 24 | M | subpool/lvm/writer.sh:7; lvm/default.nix:210 (vgcreate without `-s`) | extent size 4 MiB in the written image and in vgcreate | ADAPTER | `...subpool.adapters.lvm.extent.size` (writer and vgcreate both read it) | `"4MiB"` |
| 25 | L | subpool/lvm/writer.sh:5-6 | data start 1 MiB, metadata from 4 KiB | ADAPTER | `...subpool.adapters.lvm.metadata.size` | `"1MiB"` |
| 26 | H | platform/linux/volume_growth/default.nix:118 | free space checked every 60 s | PORT | `...volumes.(volume).growth.interval.seconds` (beside `reserve`, `step`, `limit`) | `60` |
| 27 | M | filesystem/squashfs/default.nix:41 | memory layer of the root is tmpfs `size=95%`, `mode=0755` | ADAPTER | `...partitions.(partition).filesystem.adapters.squashfs.memory = { size; mode; }` | `"95%"`, `"0755"` |
| 28 | L | squashfs:29 | `mksquashfs -comp zstd` | ADAPTER | `...filesystem.adapters.squashfs.compression` | `"zstd"` |
| 29 | L | file_system_declarations/ext4/default.nix:76, 158 | ext4 block size 4096, no feature choice | ADAPTER | `...filesystem.adapters.ext4.block.size`; `...ext4.features` | `4096`; `[ ]` |
| 30 | L | file_system_declarations/btrfs/default.nix:158, 369 | mkfs.btrfs with the tool's default profiles and checksum | ADAPTER | `...filesystem.adapters.btrfs.profiles = { data; metadata; }`, `...btrfs.checksum` (null = tool default) | `null` |
| 31 | L | ext4:185, btrfs:300, vfat:40 | label derived from the entry name (vfat: first 11 letters, upper case) | PORT | `...filesystem.label` (null = derived) | `null` |
| 32 | M | persistence/bind_mount/default.nix:50, 297 | persisted homes get mode 0700 | PORT | `system.storage.persistence.homes.mode` | `"0700"` |
| 33 | L | swap/linux/default.nix:142 | `swapon` without priority or discard | PORT | `system.storage.swap.file.priority`; `system.storage.swap.file.discard` enum `forwarding`, `refusal` | `null`; `"refusal"` |
| 34 | L | swap/linux:27-28 | resumption record at `/var/lib/swap/resumption` | ADAPTER | `system.storage.swap.adapters.linux.resumption.record` | `"/var/lib/swap/resumption"` |
| 35 | L | shares/nine_p/default.nix:11 | `msize=1048576,cache=loose` | ADAPTER | `system.storage.shares.(share).adapters.nine_p.options` | today's list |

### system.startup.bootloader (port) / grub_efi, grub_bios, grub_libreboot, limine

The GRUB adapters share `grub_menu.settings_fields`, so each GRUB item is one adapter setting
in all three adapters.

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 36 | H | platform/linux/grub_core_image/default.nix:42, 52-55 | no menu found: restart after 30 s, Escape opens the shell | ADAPTER | `system.startup.bootloader.adapters.grub_efi.core_image.restart.delay.seconds` (null = shell, no restart) | `30` |
| 37 | M | grub_core_image:86-121 | fixed module list of the core image | ADAPTER | `...adapters.grub_efi.core_image.modules` (additions to the required ones) | `[ ]` |
| 38 | H | grub_menu/default.nix:385 | after the selected entry GRUB falls back through 9 entries, then Restart | ADAPTER | `...adapters.grub_efi.menu.fallback.depth` | `9` |
| 39 | M | grub_menu:139-147, 572 | entry "Firmware setup" always present on UEFI, 5 s message where none exists | ADAPTER | `...adapters.grub_efi.menu.entries.firmware_setup = { presence; title; }`, presence enum `inclusion`, `omission` | `"inclusion"`, `"Firmware setup"` |
| 40 | M | grub_menu:148-152, 573 | entry "Restart" always last | ADAPTER | `...adapters.grub_efi.menu.entries.restart = { presence; title; }` | `"inclusion"`, `"Restart"` |
| 41 | M | platform/linux/boot_menu/default.nix:76-77 | entry title `cymenixos <generation> <flavor>`, identifier `<flavor>-<generation>` | PORT | `system.startup.bootloader.menu.entries.title` (template with `@generation@`, `@flavor@`) | `"cymenixos @generation@ @flavor@"` |
| 42 | M | boot_menu:36-44 | default flavor first, others in name order | PORT | `system.startup.bootloader.menu.entries.order` (list of flavors, empty = today) | `[ ]` |
| 43 | M | grub_menu/appearance/default.nix:52-56 | colours white/black, black/white, cyan/blue, white/blue | ADAPTER | `...adapters.grub_efi.appearance.colors = { normal; highlight; menu = { normal; highlight; }; }` | today's colours |
| 44 | L | grub_menu:416; appearance:41 | `set gfxpayload=keep` | ADAPTER | `...adapters.grub_efi.appearance.graphics_payload` | `"retain"` |
| 45 | L | grub_menu:500-501, 595 | grubenv block 1024 bytes | ADAPTER | `...adapters.grub_efi.menu.environment.size` (the transition already reads it from the interface) | `1024` |
| 46 | M | grub_menu:172-173 | Boot#### numbers of firmware entries: block start 0xC0, 48 blocks, chosen by a hash of the flavor | ADAPTER | `...adapters.grub_efi.firmware.entries.blocks = { start; count; }` | `192`, `48` |
| 47 | L | grub_menu/firmware_entry/default.nix:16, 120 | label "CymenixOS <flavor> <ordinal>" | ADAPTER | `...adapters.grub_efi.firmware.entries.label` | `"CymenixOS"` |
| 48 | M | firmware_entry:19, 110 | 4 MiB retained free on the EFI system partition | ADAPTER | `...adapters.grub_efi.firmware.entries.reserve` | `"4MiB"` |
| 49 | L | grub_menu/firmware_driver/default.nix:14-15 | Driver#### label "CymenixOS driver", variables from 0xC000 | ADAPTER | `...adapters.grub_efi.firmware.drivers = { label; variable_base; }` | `"CymenixOS driver"`, `"0xC000"` |
| 50 | L | grub_menu/enrollment/default.nix:28 | signature owner GUID of db, KEK, PK | ADAPTER | `system.startup.signature.adapters.uefi_image.owner` | `"6f1c3b8e-2d4a-4e5b-9c7d-0a8e1f2b3c4d"` |
| 51 | L | platform/linux/memory_start/default.nix:14-15 | BootNext entry 0xBF00, label "CymenixOS memory" | ADAPTER | `...adapters.grub_efi.memory_start.entry = { variable; label; }` | `"BF00"`, `"CymenixOS memory"` |
| 52 | L | memory_start:58, 133 | 2 s before reboot or kexec of the system in memory | ADAPTER | `...adapters.grub_efi.memory_start.delay.seconds` | `2` |
| 53 | L | memory_start:74 | 4 MiB margin beside kernel and initrd on the target file system | ADAPTER | `...adapters.grub_efi.memory_start.reserve` | `"4MiB"` |

### system.hardware.firmware.flash (port) / coreboot (adapter)

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 54 | M | flash/coreboot/default.nix:82-84 | flash menu `timeout=2`, `default=0`, `fallback=1` | PORT | `system.hardware.firmware.flash.menu.timeout.seconds`; `...menu.entries.order` | `2`; `[ "cymenixos" "rescue" ]` |
| 55 | M | coreboot:77-79, 97 | serial unit 0 at 115200 baud, rescue console `ttyS0,115200 tty0` | PORT | `system.hardware.firmware.flash.serial = { unit; speed; }`; `...flash.rescue.parameters` | `0`, `115200`; `[ "console=ttyS0,115200" "console=tty0" ]` |
| 56 | L | coreboot:85, 95 | entry titles "cymenixos", "rescue" | PORT | `system.hardware.firmware.flash.menu.entries.(entry).title` | today's titles |
| 57 | L | coreboot:19-61 | fixed module list of the payload GRUB | ADAPTER | `...flash.adapters.coreboot.modules` (additions) | `[ ]` |
| 58 | L | coreboot:191 | font `euro.pf2` | ADAPTER | `...flash.adapters.coreboot.font` | `"euro.pf2"` |
| 59 | L | coreboot/rescue_initramfs/default.nix:43-45 | rescue network: DHCP on every interface, `dropbear -R -s -j -k` | PORT | `system.hardware.firmware.flash.rescue.network` (same structure as #1, #2) | every interface, DHCP |

Style fix: `payload_name` is flat; nest as `payload.name`.

### system.hardware.processor (port, no settings today) / amd, intel

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 60 | H | hardware/processor/intel/default.nix:20-22 | kernel parameter `i915.enable_gvt=1` on every Intel machine | ADAPTER | `system.hardware.processor.adapters.intel.graphics.virtualization` enum `activation`, `omission` | `"activation"` |
| 61 | H | intel:13-14; amd:12-13 | microcode archive always prepended | PORT | `system.hardware.processor.microcode` enum `update`, `omission` | `"update"` |
| 62 | H | intel:13 (`kvm_intel` on demand); amd:12 (`kvm_amd` at start) | virtualization module always loaded, and loaded differently per vendor | PORT | `system.hardware.processor.virtualization` enum `start`, `demand`, `omission` | intel `"demand"`, amd `"start"` |
| 63 | L | intel:36 | intel-gpu-tools always installed | ADAPTER | `...processor.adapters.intel.programs` | `[ intel-gpu-tools ]` |

### system.users (port) / account_database (adapter)

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 64 | H | users/account_database/default.nix:31 | every account has no supplementary groups | PORT | `system.users.accounts.(account).groups` | `[ ]` |
| 65 | H | account_database:33; platform/linux/default.nix:115-117 | home `/root` or `/home/<name>` | PORT | `system.users.accounts.(account).home` (null = today) | `null` |
| 66 | M | account_database:34 | identifier 0 for root, automatic for the rest | PORT | `system.users.accounts.(account).identifier` | `null` |
| 67 | L | account_database:28-35 | no description (GECOS) | PORT | `system.users.accounts.(account).description` | `null` |

### flavors.(flavor).startup.kernel (port) / linux, cachyos_eac

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 68 | H | startup/kernel/cachyos_eac/default.nix:39-47 | parameters `printk.devkmsg=on loglevel=7 lockdown=integrity iommu.passthrough=0 lsm=landlock,lockdown,yama,integrity,bpf module.sig_enforce=1 sysctl.kernel.kexec_load_disabled=1` prepended, the owner can only append | ADAPTER | `flavors.(flavor).startup.kernel.adapters.cachyos_eac.parameters` (removable list, separate from the port's `parameters`) | the seven parameters |
| 69 | M | startup/kernel/linux/default.nix:83-85 | `printk.devkmsg=on` always | ADAPTER | `flavors.(flavor).startup.kernel.adapters.linux.parameters` | `[ "printk.devkmsg=on" ]` |
| 70 | M | linux/module_signature/key_configuration.cnf:2; signature.sh:7 | module signing key RSA 4096, sha512, 36500 days | ADAPTER | `...kernel.adapters.linux.modules.signature = { key.size; digest; validity.days; }` | `4096`, `"sha512"`, `36500` |

### flavors.(flavor).startup.initramfs (port) / cpio

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 71 | M | initramfs/cpio/default.nix:170 | an early error always opens the rescue shell on the console | PORT | `flavors.(flavor).startup.initramfs.rescue` enum `shell`, `restart` | `"shell"` |
| 72 | L | cpio:205 | archive compressed with zstd | ADAPTER | `...initramfs.adapters.cpio.compression` | `"zstd"` |

### flavors.(flavor).startup.init (port, no settings today) / runit

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 73 | H | startup/init/runit/default.nix:88-98 | a service that exits with an error restarts after 5 s | PORT | `flavors.(flavor).startup.init.services.restart.delay.seconds` | `5` |
| 74 | H | runit:101-104 | a dependency must be ready within 15 s, checked every 100 ms | PORT | `flavors.(flavor).startup.init.services.readiness.retry = { interval.milliseconds; time_bound.milliseconds; }` | `100`, `15000` |
| 75 | H | runit/shutdown/default.nix:11-13 | shutdown: SIGTERM, 2 s, SIGKILL | PORT | `flavors.(flavor).startup.init.shutdown.termination.delay.seconds` | `2` |
| 76 | L | runit/shutdown:16-23 | a loaded kexec kernel always starts on shutdown | PORT | `flavors.(flavor).startup.init.shutdown.kexec` enum `start`, `omission` | `"start"` |

### flavors.(flavor).base.logging (port, no settings today) / svlogd

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 77 | H | base/logging/svlogd/default.nix:12-13 | no svlogd `config`: rotation at svlogd's 1 MB, 10 files retained | PORT | `flavors.(flavor).base.logging.rotation = { size; count; }` (svlogd writes it as `s`, `n` into `config`) | `"1M"`, `10` |
| 78 | M | svlogd:13 | log directory `/var/log` | PORT | `flavors.(flavor).base.logging.directory` | `"/var/log"` |
| 79 | L | svlogd:12 | `-tt` timestamps (UTC, human readable) | ADAPTER | `...logging.adapters.svlogd.timestamps` enum `human`, `tai64n`, `omission` | `"human"` |

### flavors.(flavor).base.hierarchy (port) / linux; userland; userspace_file_systems; shells

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 80 | M | base/hierarchy/linux/default.nix:360-362 | `/run` and `/tmp` are tmpfs with no size limit | ADAPTER | `flavors.(flavor).base.hierarchy.adapters.linux.memory_file_systems = { runtime.size; temporary_files.size; }` (null = kernel default) | `null` |
| 81 | L | hierarchy/linux:92 | devpts `mode=0620,ptmxmode=0666` | ADAPTER | `...hierarchy.adapters.linux.pseudo_terminals = { mode; multiplexer_mode; }` | `"0620"`, `"0666"` |
| 82 | L | base/userspace_file_systems/fuse/default.nix:29 | `mount_max = 1000` | ADAPTER | `flavors.(flavor).base.userspace_file_systems.adapters.fuse.mounts.limit` | `1000` |
| 83 | L | base/shells/zsh/foreign_code/zshrc:34-36 | history 2000 lines in `~/.zsh_history` | ADAPTER | `flavors.(flavor).base.shells.adapters.zsh.history = { size; file; }` | `2000`, `"$HOME/.zsh_history"` |

### flavors.(flavor).hardware.*

| # | P | write | hardwired | kind | proposed path | default |
|---|---|---|---|---|---|---|
| 84 | M | hardware/firmware/updates/fwupd/default.nix:96-101 | catalog refresh hourly at minute 0, spread up to 3600 s | PORT | `flavors.(flavor).hardware.firmware.updates.catalog.refresh = { minute; delay_bound.seconds; }` | `0`, `3600` |
| 85 | M | hardware/devices/eudev/default.nix:61, 110 | `udevadm settle` with its default bound (120 s) | PORT | `flavors.(flavor).hardware.devices.settlement.time_bound.seconds` | `120` |
| 86 | M | hardware/devices/default.nix (no settings) | a machine cannot state rules of its own, only adapters contribute them | PORT | `flavors.(flavor).hardware.devices.rules` (list of rule texts) | `[ ]` |
| 87 | L | hardware/devices/eudev/access/default.nix:41 | every access rule `MODE="0660"` | ADAPTER | `...hardware.devices.adapters.eudev.access.mode` | `"0660"` |
| 88 | M | hardware/processor/frequency_scaling/cpupower/default.nix:31-33 | only the governor, no frequency bounds or energy preference | ADAPTER | `...frequency_scaling.adapters.cpupower.frequency = { minimum; maximum; }`; `...cpupower.energy_preference` | `null`; `null` |
| 89 | M | frequency_scaling/auto_cpufreq/default.nix:54 | daemon without configuration (governor and turbo per power source fixed by the tool) | ADAPTER | `...frequency_scaling.adapters.auto_cpufreq.power_sources = { charger = { governor; turbo; }; battery = { governor; turbo; }; }` | `null` (tool default) |
| 90 | L | thermal_management/thermald/default.nix:14-15 | `--no-daemon --dbus-enable`, no configuration file | ADAPTER | `...thermal_management.adapters.thermald.configuration` | `null` |
| 91 | M | graphics/nvidia/default.nix:96-98 | `nvidia-drm.modeset=1 nvidia-drm.fbdev=1` | ADAPTER | `...graphics.adapters.nvidia.display = { modesetting; framebuffer; }` enums `activation`, `omission` | `"activation"`, `"activation"` |
| 92 | L | battery/thinkpad/default.nix:30-33 | thresholds retried every 500 ms for 10 s | ADAPTER | `...battery.adapters.thinkpad.retry = { interval.milliseconds; time_bound.milliseconds; }` | `500`, `10000` |
| 93 | L | peripherals/bus_bridges/ftdi/default.nix:8-12 | only products 6010, 6011, 6014 of vendor 0403 (FT232R 6001, FT230X 6015 are missing) | ADAPTER | `...bus_bridges.adapters.ftdi.products` | `[ "6010" "6011" "6014" ]` |
| 94 | L | peripherals/lighting/openrgb/default.nix:69-72; openrgb/pause.sh:19-25 | readiness 1 s / 60 s; pause waits 5 s for openrgb to end | ADAPTER | `...lighting.adapters.openrgb.readiness.retry`; `...openrgb.pause.time_bound.seconds` | `1000`, `60000`; `5` |
| 95 | L | peripherals/printing/cups/default.nix:97-100, 175 | color manager readiness 100 ms / 10 s; port 631 | ADAPTER | `...printing.adapters.cups.readiness.retry`; `...cups.listen.port` | `100`, `10000`; `631` |

Style fix in this group: `remapping.timeout_milliseconds` is flat; nest as `timeout.milliseconds`.

### Retained as plumbing, not proposed

- grub_core_image `--prefix=/boot/grub`, memdisk, `search --no-floppy`, `--disable-shim-lock`;
  the GRUB format list (grub_menu:607); environment paths (grub_menu:490-499); the "refused"
  kernel fallback (grub_menu:397). These are required for the chain to work at all.
- load_option device path bytes, Boot#### attributes 1 and Driver#### attributes 3, the firmware
  variable GUIDs (firmware_attempt, enrollment). They are UEFI formats.
- LVM `udev_sync=0` and `obtain_device_list_from_udev=0` (no udev in the initramfs), dataset
  `mountpoint=legacy`, overlay layer paths, `/sysroot`, unlock pipe and key paths in `/run`.
- The modules af_packet, dm_mod, dm_crypt, cbc, fuse, efivarfs that a feature needs, and the
  nvidia refusals nouveau, nova_core, nvidiafb, which the driver requires.
- Device recognition IDs (Razer 1532, Focusrite 1235) and the D-Bus policy of bluez.
- Packaging patches below platform/linux/packages/foreign_code.

### Outside this scope, noticed

- platform/linux/terminal_login:13-25: agetty baud list `115200,38400,9600`, `--noclear`,
  `empty_password = "acceptance"`. Its consumer is `flavors.(flavor).session.login`.
- The bootloader's `files.retention` (3) and the endpoint's 8 sealing slots are independent;
  with several flavors and older kernels the slots run out first. A declared `sealing.slots`
  (#4) lets the owner match them.

Count: 95 items (22 high, 34 medium, 39 low).
