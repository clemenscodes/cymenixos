# Obs

The adapter `obs` of the role `flavors.(flavor).session.desktop.capture.recording`: OBS
Studio in the programs of its user, built with CUDA by default, with its plugins for capture, audio,
encoding, automation, filters, sources and overlays, and the GStreamer plugins its plugin for
GStreamer loads. OBS starts in the tray with the profile `Default`, its replay buffer and a
recording.

obs-websocket listens on port 4455 with the password in the file that `websocket.password_file`
names, a secret such as one the machine decrypts. A step of every activation, run with the rights
of the user, reads that file at that moment and writes the configuration of obs-websocket,
readable by the user alone, so the password never enters the store. A second step creates the
directory of the recordings, the place `videos` of the directories of the person below the home of
its user.

`foreign_code/basic.ini` is the profile: 1920 by 1080 pixels at 60 frames a second, recorded into
Matroska files below that directory, with the `encoders` of its settings, `file` for
the recording and `stream` for the stream, `obs_x264` by default for both, AAC audio and a replay
buffer of 30 seconds. The files of the profile and the settings of both encoders are restored by
every switch, and the directory of the scenes exists in the home. `.config/obs-studio` and
`.local/share/flatpak/db`, where the desktop portal keeps the permission to capture the screen,
survive every boot of an ephemeral root.

The programs below `foreign_code/programs` control OBS: `obs-launch` starts it, `obs-toggle`
starts it or stops its replay buffer and its recording, waits up to 30 seconds until the recording
is closed and then ends OBS through `SIGINT`, the way it quits from its own window,
`obs-ensure-open` and `obs-ensure-closed` bring it to the running and recording state or to the
stopped one, `obs-cmd` is obs-cmd with the address of obs-websocket read from its configuration,
`obs-record-toggle`, `obs-stream-toggle`, `obs-replay-toggle`, `obs-replay-save`,
`obs-vcam-toggle` and `obs-status` toggle and report its outputs, and `obs-reset-config` removes
the files of the profile. `foreign_code/com.obsproject.Studio.desktop` becomes the entry of OBS in
`.local/share/applications`, which starts `obs-toggle`. The desktop of the same user binds `SUPER`
and `O` to `obs-toggle`, and `SUPER`, `CTRL` and `O`, `T`, `B`, `S` or `V` to the toggle of the
recording, the stream, the replay buffer, the saving of the replay and the virtual camera.

Its interface names `obs-toggle` as the command that starts OBS and `com.obsproject.Studio.desktop`
as its desktop entry, and OBS opens no media type.
