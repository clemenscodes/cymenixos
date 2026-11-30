# Server

The port `flavors.(flavor).audio.server`: what the machine gives the sound server of every person
at once, before any of them logs in. The sound server itself is a role of each person,
`flavors.(flavor).session.audio`, which runs in the sessions of that person alone and needs this
port. The machine keeps the rules of the sound devices and the tools of the sound of the kernel,
and the realtime scheduling of every server through the port
`flavors.(flavor).security.realtime_priority`.
