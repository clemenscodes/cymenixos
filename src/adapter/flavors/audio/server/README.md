# Server

The port `flavors.(flavor).audio.server`: what the machine gives the sound server of every account
at once, before any of them logs in. The sound server itself is a role of each account,
`flavors.(flavor).session.audio`, which runs in the sessions of that account alone and needs this
port. The machine retains the rules of the sound devices and the tools of the sound of the kernel,
and the realtime scheduling of every server through the port
`flavors.(flavor).security.realtime_priority`.

Its interface states no package, since a package is knowledge of a tool, and its `protocols`, every protocol the server offers its clients,
among `pulseaudio`, `alsa` and `jack`, so a service of the machine, such as a player of music,
chooses an output the server serves without knowing its adapter. The port names only the
protocols that several servers serve, each a standard of its own; the protocol a server retains to
itself is no concept of the port, since only a client that knows that server could speak it.
