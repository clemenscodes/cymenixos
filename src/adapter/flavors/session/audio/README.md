# Audio

The port `flavors.(flavor).session.audio`, an `Option`: the sound server of a person, which mixes
the sound of every program the person runs and offers it the interfaces of ALSA, Pulse and JACK.
It is a role: the node of a flavor names the server of every user, and
`preferences.(user).session.audio` names the server of one user, which runs in the sessions of
that user alone.

Its `clock` states the `rate`, the sample rate the server runs at, 48000 by default, the
`quantum`, the buffer of the server, with its `size` in frames, 1024 by default, and the `minimum`
and `maximum` the server may choose for a client, 32 and 2048 by default, and the
`allowed_rates`, the sample rates it may switch between, 48000 alone by default. Every default is
the one of the server itself. Its `mixer`, none by default, is the program a person adjusts the
volumes with, such as `pavucontrol`, which the home of the person receives. Its `outputs`, none by
default, are the outputs a person switches between, in order, each with the `device`, a part of
the name of the output as the server lists it, and the `title` the switch announces. Its `volume`
states the `step` by which an action of the volume changes it, 5 percent by default, and its
`limit`, the percent no raise exceeds, none by default.

Its interface states its `socket`, by its `protocol`, `pulseaudio` alone so far, and its `path`
below the runtime directory of its user, so a service of the machine, such as the remote desktop,
reaches the sound of a user without knowing the adapter of the server. It states the `mixer` as an
application with its `command`, none without a mixer, the `output_switch`, the invocation that
switches to the next output and announces it, none without outputs, and the actions of the
`volume`, `raise`, `lower` and `mute`, of the `sink`, the default output, and of the `source`, the
default input, each an invocation. So a panel or a binding of keys reaches the mixer, the switch
and the volume through this port, without knowing the adapter of the server.

What serves every user at once stays with the machine: the rules of the sound devices are the
port `flavors.(flavor).audio.server`, the realtime scheduling is the port
`flavors.(flavor).security.realtime_priority`, and the seat gives the devices to the user whose
session is active.
