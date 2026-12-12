# Server

The port `flavors.(flavor).audio.server`: what the machine gives the sound server of every person
at once, before any of them logs in. The sound server itself is a role of each person,
`flavors.(flavor).session.audio`, which runs in the sessions of that person alone and needs this
port. The machine keeps the rules of the sound devices and the tools of the sound of the kernel,
and the realtime scheduling of every server through the port
`flavors.(flavor).security.realtime_priority`.

Its interface states the `package` of the sound server, so the role of a person runs the same
server the machine prepares, and its `protocols`, every protocol the server offers its clients,
among `pipewire`, `pulseaudio`, `alsa` and `jack`, so a service of the machine, such as a player of
music, chooses an output the server serves without knowing its adapter.
