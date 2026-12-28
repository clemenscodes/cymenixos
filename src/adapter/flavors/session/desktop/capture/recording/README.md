# Recording

The port `flavors.(flavor).session.desktop.capture.recording`, an `Option` of a list of adapters:
every program that records and streams the screen, side by side, which its node selects by name in
`adapter`, such as `adapter = [ "obs" ];`, with the settings of each under `adapters.<name>`. Every
one of them that saves into the directories of the account, such as `obs`, requires them itself,
`flavors.(flavor).applications.files.directories`, whose location `videos` receives the recordings,
like the screenshots receive theirs from the same role. The interface of each is the interface of
an application of `src/core/applications`: the `command` that starts the program and the media
types it opens, and the `key_bindings` it offers the desktop. An adapter for Linux offers its desktop entry in the channel `applications`, beside
its command. Each of them also reads the theme of the flavor,
`flavors.(flavor).appearance.theme`, and its text font,
`flavors.(flavor).appearance.fonts.text`, where the flavor has them.

Its settings state what an account decides about a recording, whatever program makes it. By default
each retains the choice of the program itself:

- `chords`, the chords of the desktop for the `application` itself, the `recording`, the
  `streaming`, the `camera` and the `replay`, whose `buffer` starts and stops the replay buffer and
  whose `preservation` saves it. Each is the `modifiers` and the `key` of a chord of the desktop,
  or none, the default.
- `video`, its `rate` in frames a second and the `base` and the `output` of its `resolution`, each
  a `width` and a `height` in pixels, or none.
- `file`, the `container` of a recording, `mkv`, `mp4`, `mov`, `flv`, `ts` or `m3u8`, or none.
- `replay`, the replay buffer with its `duration`, a `duration` of `cymenixos.process.structures`,
  or none, so the program retains no replay buffer of its own.
- `start`, the `outputs` the program starts with it, among `recording`, `streaming`,
  `replay_buffer` and `camera`. By default it starts none.
- `appearance`, the exception of the appearance of `src/core/appearance`. Its `theme` and its
  `fonts.text` replace the values they state in the theme and the text font of the flavor, and either
  set to `null` declines it, so the program retains its own look. By default
  it states nothing.
