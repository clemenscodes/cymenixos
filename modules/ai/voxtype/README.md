# Voxtype

The Parakeet engine opens the USB microphone through ALSA at 16 kHz, while PipeWire claims ALSA
devices at 48 kHz. When voxtype starts before PipeWire has finished with the devices, the microphone
changes its sample rate and PipeWire ends itself. The service therefore waits before it starts.

`voxtype-meeting-export` waits for the end of the recording and for the transcription of every
chunk. Without a meeting it takes the latest one with content. It names a symlink after the time of
the recording, and adds the short identifier where two meetings share a minute.
