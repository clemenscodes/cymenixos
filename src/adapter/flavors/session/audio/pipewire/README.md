# Pipewire

The adapter `pipewire` of the port `flavors.(flavor).session.audio`: pipewire as the sound server
of one user. It needs the audio of the machine, `flavors.(flavor).audio.server`, which gives the
sound devices their rules and needs the realtime priority of the flavor, from which the server
requests the realtime scheduling of its threads, and whose `package` is the pipewire every
service, plugin and device of ALSA of the user runs, so a user runs the server the machine
prepares for.

The server runs as three services of its user alone, which start at the first login of that user:
`pipewire`, `wireplumber` and `pipewire_pulse`, which offers the interface of Pulse. The home of
its user receives the programs of the server: pipewire, wireplumber and the client of Pulse, and
the `mixer` of the port where it names one. Where the port states `outputs`, the home also
receives the program `audio-output-switch` of `output_switch.sh`, which makes the output after the
current one in that list the default of wireplumber, skips an output that is not present and
announces the title through `notify-send` of libnotify, so a binding of the desktop such as
`SUPER + A` switches between them. The
home keeps `.local/state/wireplumber` across starts, where wireplumber remembers the volume of
every device and the default devices, so a root that a start resets keeps them. Its interface
states the socket of `pipewire_pulse`, `pulse/native` below the runtime directory of the user, of
the protocol `pulseaudio`, the `mixer` with the main program of its package as its `command`, the
`output_switch`, which runs `audio-output-switch`, and the actions of the `volume` through
`wpctl` of wireplumber: `raise` and `lower` change the volume of `@DEFAULT_AUDIO_SINK@`, the
default output, or of `@DEFAULT_AUDIO_SOURCE@`, the default input, by the `step` of the port,
where a `limit` is stated `raise` passes it as `--limit`, 150 percent as `1.50`, and `mute`
toggles the mute. The `clock` of the port, its `rate`, its `allowed_rates` and its
`quantum` with its `size`, its `minimum` and its `maximum`, fills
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
