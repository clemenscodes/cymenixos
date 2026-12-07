# Voxtype

The adapter `voxtype` of the port `preferences.(user).applications.dictation`: Voxtype, which
records the speech of a person and transcribes it on the machine with Whisper, by default built
with Vulkan, so the graphics of the machine transcribe, whatever their vendor. Its daemon runs as a
service of the login of the person, `voxtype daemon`, with `~/.config/voxtype/config.toml`, which
names the engine `whisper`, the `model`, a file of Whisper fetched by its `url` and its `hash`, by
default `large-v3-turbo`, and the `language`, by default `en`, translates nothing, reads spoken
punctuation, notifies nothing and places every transcription into the clipboard. The desktop binds
`SUPER + T` to start and to end a recording and `SUPER + CTRL + T` to cancel one.
