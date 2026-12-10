# Audio

The port `flavors.(flavor).session.audio`, an `Option`: the sound server of a person, which mixes
the sound of every program the person runs and offers it the interfaces of ALSA, Pulse and JACK.
It is a role: the node of a flavor names the server of every user, and
`preferences.(user).session.audio` names the server of one user, which runs in the sessions of
that user alone.

Its `clock` states the `rate`, the sample rate the server runs at, 48000 by default, the
`quantum`, the size of the buffer of the server in frames, 1024 by default, and the
`allowed_rates`, the sample rates it may switch between, 48000 alone by default. Its `outputs`,
none by default, are the outputs a person switches between, in order, each with the `device`, a
part of the name of the output as the server lists it, and the `title` the switch announces. Its interface
states its `socket`, by its `protocol`, `pulseaudio` alone so far, and its `path` below the
runtime directory of its user, so a service of the machine, such as the remote desktop, reaches
the sound of a user without knowing the adapter of the server.

What serves every user at once stays with the machine: the rules of the sound devices are the
port `flavors.(flavor).audio.server`, the realtime scheduling is the port
`flavors.(flavor).security.realtime_priority`, and the seat gives the devices to the user whose
session is active.
