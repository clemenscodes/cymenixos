# Obs

The adapter `obs` of the role `flavors.(flavor).session.desktop.capture.recording`: OBS Studio in
the programs of its user, with the `plugins` and the `codecs` of its settings, such as the plugins
of OBS for capture and filters and the GStreamer plugins its plugin for GStreamer loads. Both are
lists of packages, empty by default, and its `package` is OBS itself, `obs-studio` by default.

obs-websocket listens on the `port` of its `websocket`, 4455 by default, with the password in the
file that `websocket.password_file` names, a secret such as one the machine decrypts, and shows
its `alerts` only where they are `alert_presence`. A step of every activation, run with the rights
of the user, reads that file at that moment and writes the configuration of obs-websocket,
readable by the user alone, so the password never enters the store. A second step creates the
directory of the recordings, the place `videos` of the directories of the person below the home of
its user.

Its `profile` names the profile of OBS, `Untitled` by default as in OBS itself. Every switch
restores three files of it: `basic.ini`, which it writes from the settings, and the parameters of
both encoders, `recordEncoder.json` and `streamEncoder.json`. The profile always records in the
advanced mode into the directory of the recordings with the `encoders` of its settings, `file` for
the recording and `stream` for the stream, `obs_x264` by default for both, and `audio`,
`ffmpeg_aac` by default. Every other line of the profile appears only where a setting states it,
so OBS keeps its own default for the rest:

- from the port: the `video` with its rate and its resolution, the `container` of the `file`, the
  `replay` buffer with its duration, and the `chords` of the recording, the streaming, the replay
  and the camera, which OBS also receives as its own hotkeys.
- `encoders.parameters`, for the `file` and the `stream` each, the `rate_control`, the `bitrate`
  in kilobits a second, the `quantization`, the constant quantization parameter that the NVENC
  encoders read as `cqp`, the `preset`, the `multipass`, the `lookahead` and the
  `adaptive_quantization`, each `feature_presence` or `feature_absence`, and the
  `bidirectional_frames`.
- `video`, the `format`, the `space`, the `range` and the `levels` of its `color`, the
  `standard_white` and the `high_range_peak` in nits, and its `scaling`.
- `file`, the `name` of a recording as a pattern of OBS, such as `%CCYY-%MM-%DD_%hh-%mm-%ss`.
- `replay`, the `size` of the replay buffer in `megabytes`.
- `audio`, its `tracks`, at most six, each with its `name`, its `bitrate` and its `recording`,
  `recording_inclusion` where the recording contains the track, its sample `rate` and its
  `channels`.
- `streaming`, the `reconnection` with its `delay` and its `attempts`, and the `address_family`.

`.config/obs-studio` and `.local/share/flatpak/db`, where the desktop portal keeps the permission
to capture the screen, survive every boot of an ephemeral root, and the directory of the scenes
exists in the home.

The programs below `foreign_code/programs` control OBS: `obs-launch` starts it with its profile,
in the tray where its `window` is `tray_minimization` and not `window_presence`, the default, and
with the `outputs` of the `start` of the port. `obs-toggle` starts it, or stops its replay buffer
and its recording, waits until the recording is closed and then ends OBS through `SIGINT`, the
way it quits from its own window. Its `patience`, a `duration`, bounds each wait, and without one
it waits as long as OBS needs. `obs-ensure-open` starts OBS, or the `outputs` of the `start` of the
port in a running OBS, each through its file below `foreign_code/starts`, and `obs-ensure-closed`
brings it to the stopped state. `obs-cmd` is
obs-cmd with the address of obs-websocket read from its configuration, `obs-record-toggle`,
`obs-stream-toggle`, `obs-replay-toggle`, `obs-replay-save`, `obs-vcam-toggle` and `obs-status`
toggle and report its outputs, and `obs-reset-config` removes the files of the profile.
`foreign_code/com.obsproject.Studio.desktop` becomes the entry of OBS in
`.local/share/applications`, which starts `obs-toggle`. The `chords` of the port become key
bindings it contributes to the desktop of the same user: the `application` starts `obs-toggle`,
and the others toggle the recording, the stream, the replay buffer and the virtual camera, or save
the replay.

Where the flavor has a theme or a text font, obs writes the theme
`.config/obs-studio/themes/cymenixos.ovt`, a variant of Yami, or of its light variant where the
mode of the theme is `light_mode`. It sets the background, the surface, the foreground, the
subtext, the accent, the highlight, the border, the selection and the states of the palette,
each without its alpha, and the family and the size of the text font. A further step of every
activation, `foreign_code/programs/obs-theme-configuration.sh`, selects it as `com.cymenixos.Theme`
in `[Appearance]` of `.config/obs-studio/user.ini` and leaves every other line of that file as OBS
wrote it. The `appearance` of the port changes the values or declines the theme and the font, and
where both are absent obs writes no theme, and the same step removes the selection of
`com.cymenixos.Theme` it may have left in `user.ini`, so OBS keeps its own theme.

Its interface names `obs-toggle` as the command that starts OBS and `com.obsproject.Studio.desktop`
as its desktop entry, and OBS opens no media type.
