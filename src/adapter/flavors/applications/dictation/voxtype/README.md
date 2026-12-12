# Voxtype

The adapter `voxtype` of the port `preferences.(user).applications.dictation`: Voxtype, which
records the speech of a person and transcribes it on the machine with Whisper, by default built
with Vulkan, so the graphics of the machine transcribe, whatever their vendor. Its daemon runs as a
service of the graphical session of the person, `voxtype daemon`, since it writes every
transcription into the clipboard of the display that session names, with `~/.config/voxtype/config.toml`, which
names the engine `whisper`, the `model`, a file of Whisper fetched by its `url` and its `hash`, by
default `large-v3-turbo`, and the `language`, by default `en`, translates nothing, reads spoken
punctuation, notifies nothing and places every transcription into the clipboard. The desktop binds
`SUPER + T` to start and to end a recording and `SUPER + SHIFT + T` to cancel one, since
`SUPER + CTRL + T` toggles the stream of OBS.
