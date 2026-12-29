# Focusrite Scarlett and Shure SM7B

## Hardware

udev starts `scarlett-init` when a Focusrite device (vendor 1235) appears as a sound device.

- The driver restarts the device about 15 seconds after it connects, which starts the service again.
  Phantom power set on a freshly restarted device disconnects it for good, so a stamp on a tmpfs lets
  the service act once per start of the machine. The device stores phantom power in its own flash.
  The service writes the stamp only once it has seen the card.
- `Air` is off. Firmware 2408 and newer names the values `Off`, `Presence` and `Presence + Drive`, and
  the chain below shapes the voice.
- `useCloudLifter` sets phantom power, which a CloudLifter needs and does not pass on to the SM7B.
- Direct Monitor is off, because it routes the inputs to the line outputs, where they hiss.

## Process of the chain

The chain runs in `filter-chain.service`, a process of its own, so its fragment belongs in
`filter-chain.conf.d` and never in `pipewire.conf.d`. Inside of the daemon the chain would run on the
realtime thread of PipeWire. When it exceeds `RLIMIT_RTTIME` there, the kernel ends the daemon with
SIGKILL, without a line in the log, and all audio fails in a loop of restarts.

- The module only adds the install target and the environment to the unit of PipeWire.
- PipeWire finds LADSPA plugins by name in `LADSPA_PATH`. `mkForce` replaces the value of NixOS.
- `audio.position` is `[FL]`. `MONO` maps to a port that the node does not have, and all audio fails.
- The chain records only from the Scarlett and waits for it while it is absent, instead of taking the
  microphone of a webcam.
- WirePlumber restores no volume of the chain, because an application with automatic gain once left one
  that made the voice quieter. `SM7B_Processed` is the default input.

## Stages

The chain controls noise and dynamics and preserves the tone of the microphone. It was tuned with
recordings of this microphone in its room: -18 LUFS, -1.4 dBTP and a loudness range of about 8 LU. OBS
records the raw input on a track of its own.

1. Two high-pass filters at 85 Hz (Q 0.5412 and 1.3066, a Butterworth of fourth order) remove the
   noise of the room and the hum of the mains below the voice.
2. A gain of -3 dB, because DeepFilterNet clips above full scale. The compressor returns it.
3. DeepFilterNet with at most 30 dB of attenuation, so the voice remains natural.
4. An expander, 2:1 below -56 dBFS, lowers the tones of pumps and fans in pauses. It ignores
   everything below 200 Hz, so those tones do not open it.
5. A low shelf of -3 dB at 200 Hz against the proximity of the microphone.
6. A compressor, 3:1 from -34 dBFS, with 21 dB of makeup.
7. +2 dB at 3.5 kHz and a shelf of +2 dB from 9 kHz, because the microphone falls off above 2 kHz.
8. A de-esser between 5 and 12 kHz, 4:1 from -30 dBFS.
9. A limiter at -1.5 dBFS with 5 ms of lookahead. Its gain boost is off, because it would raise the
   output to 0 dBFS.

The patch of DeepFilterNet fixes its latency. Upstream adds a block of delay on every underrun, so the
voice drifts away from the raw input and no offset in OBS fits. Patched, a late block is silent and
the latency remains `1 + Min Processing Buffer` frames of 10 ms.
