# OBS

## Configuration

- An activation writes every configuration file that is absent, so OBS may change them at runtime.
  `obs-reset-config` deletes them, and the next switch writes the declared ones. `global.ini` belongs
  to OBS, because a file with a wrong `LastVersion` prevents the migration.
- `obs-launch` names the profile and the collection of scenes, whatever OBS used last.
- Sources and scenes have identifiers computed from their names, so they remain the same.
- OBS stores the offset of a source in nanoseconds. `trackMask` is the mask of the first tracks and
  `singleTrackMixer` that of one track. `splitEncodeModes` are the values of
  `NV_ENC_SPLIT_ENCODE_MODE`.
- `launch.environment` sets variables of OBS and of the encoder of the proxies alone.
- The websocket reports no connections, because `obs-cmd` connects for every command. Its password
  comes from a file and never from the store.
- The microphone has no filter in OBS, because `modules/io/scarlett` has already processed it. A scene
  with the microphone records it raw as well.
- `obs-pipewire-audio-capture`: `CaptureMode` 1 captures several applications, `ExceptApp` inverts the
  list, and `MatchPriorty`, written like that, prefers the name of the application to its binary.
- The screen comes from the portal. On NVIDIA `obs-launch` names the EGL vendor, because Mesa would
  otherwise come first and cannot import the buffers, and the picture remains black. The persisted
  permission store preserves the choice of the screen.
- `wlrobs` captures without the portal, which offers only 8 bits.
- `distroav` is absent because it needs the unfree SDK of NDI, and `obs-color-monitor` because it does
  not build.

## Programs

`obs-cmd` prints text: `recording status-active` succeeds only while OBS records, `streaming status`
prints `Active: true|false`, and `replay status` prints `Replay Buffer is (not) running`.

- `obs-toggle` starts OBS or ends it, and the desktop entry calls it. The running process is named
  `.obs-wrapped`, so `pgrep -x obs` never finds it.
- An end stops the replay buffer and the recording, waits until the file is complete, and then sends
  SIGINT to `.obs-wrapped` alone. SIGINT saves everything like a normal exit. SIGTERM does not, and a
  second signal may damage the collection of scenes.
- `obs-ensure-open` leads to a running OBS that records and has a replay buffer, and
  `obs-ensure-closed` to a closed one. Both change nothing when that is already so.
- `obs-proxy` creates `Proxy/<name>.mov` for every recording without one, the newest first. It never
  encodes while OBS does, because both would share the encoders and frames would be lost: it stops,
  removes the partial file and starts again on the next run. An OBS that does not answer counts as
  encoding. It runs when a recording appears, on a timer and after `obs-ensure-closed`. The GPU
  decodes and scales, and the CPU scales what the GPU cannot, such as H.264 4:4:4. A recording in 4:2:0
  that is no larger than a proxy gets none.
