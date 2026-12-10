# Pipewire

The adapter `pipewire` of the port `flavors.(flavor).session.audio`: pipewire as the sound server
of one user. It needs the audio of the machine, `flavors.(flavor).audio.server`, which gives the
sound devices their rules and needs the realtime priority of the flavor, from which the server
requests the realtime scheduling of its threads.

The server runs as three services of its user alone, which start at the first login of that user:
`pipewire`, `wireplumber` and `pipewire_pulse`, which offers the interface of Pulse. The home of
its user receives the programs of the server: pipewire, wireplumber, the client of Pulse and
`pavucontrol`, where the port states `outputs` the program `audio-output-switch`, which makes the
output after the current one in that list the default of wireplumber, skips an output that is not
present and announces the title through a notification, so a binding of the desktop such as
`SUPER + A` switches between them, and keeps `.local/state/wireplumber` across starts, where wireplumber remembers the
volume of every device and the default devices, so a root that a start resets keeps them. Its interface states the socket of `pipewire_pulse`, `pulse/native` below the
runtime directory of the user, of the protocol `pulseaudio`. The `clock` of the port, its `rate`, its `allowed_rates` and its `quantum`, fills
`foreign_code/10-clock.conf`, which goes to `.config/pipewire/pipewire.conf.d/10-clock.conf`, so
pipewire reads it after the configuration of the machine.

Programs of ALSA play through the server of their user: `.config/alsa/asoundrc`, which alsa-lib
reads after the configuration of the machine, names the plugins of ALSA for pipewire by their
path in the store, each in `foreign_code/plugin.conf`, since alsa-lib looks for its plugins in its
own package, and includes `50-pipewire.conf` and `99-pipewire-default.conf` of pipewire, each in
`foreign_code/inclusion.conf`, which define the device of pipewire and make it the default. Where
the `package` of its setting `compatibility` names the pipewire of 32 bits, every plugin names its
library for the programs of 32 bits as well, through `foreign_code/compatibility_plugin.conf`.

Programs of JACK play through the server when `pw-jack` of pipewire starts them, which names the
libraries of JACK for that program alone, so no session names a library path of its own.
