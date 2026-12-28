# Obs

The adapter `obs` of the role `flavors.(flavor).session.desktop.capture.recording`: OBS Studio in
the programs of its user, with the `plugins` and the `codecs` of its settings, such as the plugins
of OBS for capture and filters and the GStreamer plugins its plugin for GStreamer loads. Both are
lists of packages, empty by default, and its `package` is OBS itself, `obs-studio` by default.

obs-websocket listens on the `port` of its `websocket`, 4455 by default, with the password of its
`websocket.password`, a secret, such as `password = ./password;` beside the setting,
which obs offers as the secret `obs/websocket_password` of the account in `secrets` of its home and
the adapter of the secrets that claims it writes below the directory of the account, and shows
its `alerts` only where they are `true`, a boolean, `false` by default. An invocation of every activation, run with the rights
of the user, reads that written file at that moment and writes the configuration of obs-websocket,
readable by the user alone, so the password never enters the store. An invocation before
it creates the directory of the recordings, the location `videos` of the directories of the account below the home of
its user.

Its `profile` names the profile of OBS, `Untitled` by default as in OBS itself. Every switch
restores three files of it: `basic.ini`, which it writes from the settings, and the parameters of
both encoders, `recordEncoder.json` and `streamEncoder.json`. The profile always records in the
advanced mode into the directory of the recordings with the `encoders` of its settings, `file` for
the recording and `stream` for the stream, `obs_x264` by default for both, and `audio`,
`ffmpeg_aac` by default. Every other line of the profile appears only where a setting states it,
so OBS retains its own default for the rest:

- from the port: the `video` with its rate and its resolution, the `container` of the `file`, the
  `replay` buffer with its duration, and the `chords` of the recording, the streaming, the replay
  and the camera, which OBS also receives as its own hotkeys.
- `encoders.parameters`, for the `file` and the `stream` each, the `rate_control`, the `bitrate`
  in kilobits a second, the `quantization`, the constant quantization parameter that the NVENC
  encoders read as `cqp`, the `preset`, the `multipass`, the `lookahead` and the
  `adaptive_quantization`, each a boolean or none, and the
  `bidirectional_frames`.
- `video`, the `format`, the `space`, the `range` and the `levels` of its `color`, the
  `standard_white` and the `high_range_peak` in nits, and its `scaling`.
- `file`, the `name` of a recording as a pattern of OBS, such as `%CCYY-%MM-%DD_%hh-%mm-%ss`.
- `replay`, the `size` of the replay buffer in `megabytes`.
- `audio`, its `tracks`, at most six, each with its `name`, its `bitrate` and its `recording`,
  a boolean, `true` where the recording contains the track, `false` by default, its sample `rate` and its
  `channels`.
- `streaming`, the `reconnection` with its `delay` and its `attempts`, and the `address_family`.

`.config/obs-studio` and `.local/share/flatpak/db`, where the desktop portal retains the permission
to capture the screen, survive every boot of an ephemeral root, and the directory of the scenes
exists in the home.

The programs below `foreign_code/programs` control OBS: `obs-launch` starts it with its profile,
in the tray where its `window`, a boolean, is `false` and not `true`, the default, and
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
bindings it offers to the desktop of the same user: the `application` starts `obs-toggle`,
and the others toggle the recording, the stream, the replay buffer and the virtual camera, or save
the replay. Its key bindings reach the desktop through its interface, `key_bindings`, and it offers everything
of the home of its user as its realization in the channels `applications` and `home` of the
interface linux.

Where the flavor has a theme or a text font, obs writes the theme
`.config/obs-studio/themes/cymenixos.ovt`, a variant of Yami, or of its light variant where the
mode of the theme is `light_mode`. It sets the background, the surface, the foreground, the
subtext, the accent, the highlight, the border, the selection and the states of the palette,
each without its alpha, and the family and the size of the text font. A last invocation of every
activation, `foreign_code/programs/obs-theme-configuration.sh`, selects it as `com.cymenixos.Theme`
in `[Appearance]` of `.config/obs-studio/user.ini` and leaves every other line of that file as OBS
wrote it. The `appearance` of the port changes the values or declines the theme and the font, and
where both are absent obs writes no theme, and the same invocation removes the selection of
`com.cymenixos.Theme` it may have left in `user.ini`, so OBS retains its own theme.

Its interface names `obs-toggle` as the command that starts OBS, and OBS opens no media type. It
offers `com.obsproject.Studio.desktop` as the desktop entry of that command in the channel
`applications`.

It requires the directories of the account, `flavors.(flavor).applications.files.directories`, as a
dependency of its own, since the port leaves them optional; a flavor that chooses it without them
is an error of the evaluation.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.
