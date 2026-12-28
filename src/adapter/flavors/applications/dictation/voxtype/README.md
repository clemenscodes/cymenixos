# Voxtype

The adapter `voxtype` of the port `preferences.(user).applications.dictation`: Voxtype, which
records the speech of an account and transcribes it on the machine with Whisper. Its package, where
its setting `package` states none, is built with Vulkan wherever a device of the graphics of the
flavor, `flavors.(flavor).hardware.graphics`, which the adapter reads itself, offers Vulkan in its
interface, so the graphics of the machine transcribe, whatever their
vendor, and without it otherwise. Its daemon runs as a
service of the graphical session of the account, `voxtype daemon`, since it writes every
transcription into the clipboard or the input of the display that session names, with
`~/.config/voxtype/config.toml`, which names the engine `whisper` and the `model`, a file of
Whisper fetched by its `url` and its `hash`, by default `large-v3-turbo`, and turns off the hotkey
of Voxtype itself, since the desktop binds the chords.

Every setting of the port the node states becomes a line of that file: `output.target` the `mode`
of the output, `type`, `clipboard` or `paste`, `notifications` the notifications of the output,
`transcription.punctuation` the spoken punctuation, `transcription.translation` the translation
and `language` the language of Whisper. Where the node states no language, the `code` of the
language of the region of the flavor is the language of Whisper, such as `de` for `de-DE`, and the
exception `region` of the node replaces a value of the region for the dictation alone. A setting the node leaves out stays out of the file, so Voxtype retains its own
default. The chord `toggling` binds `voxtype record toggle`, which starts and
ends a recording, and the chord `cancellation` binds `voxtype record cancel`; the desktop binds
nothing for a chord left out.

Its interface offers the `status`, `voxtype status --follow --format json`, which prints the state
of the dictation in the format of Waybar whenever it changes, so a panel shows it without naming
Voxtype.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface. Its key bindings reach the desktop through its interface, `key_bindings`.
