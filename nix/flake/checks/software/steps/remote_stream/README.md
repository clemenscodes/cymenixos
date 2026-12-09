# Remote stream

A step of the check `software`: the generation of a machine of the platform Linux whose flavor `desktop` is the base of a desktop, as
in the step `desktop`: elogind as its login, runit as its account services, dbus as its
message bus, linux_pam as its stack of authentication, polkit as its authorization, which grants
alice `graphics.use` in an active local session and acknowledges the escalations of the service
account `sunshine`, rtkit, pipewire as the sound server of the machine, mesa for its graphics,
sunshine as its remote desktop, and greetd, which starts Hyprland for alice. The preferences of
alice state pipewire as her sound server and nothing else.

A program service of the machine is the client. It probes that Sunshine names the sound socket of
alice in `PULSE_SERVER`, has found an encoder of H.264 and serves its interface on the port 47990.
It then chooses a name and a random password for the administration of Sunshine through
`/api/password` of that interface, since the state of Sunshine is fresh, and a random PIN, so no
secret reaches the store. It starts `moonlight pair` of Moonlight Embedded against `127.0.0.1` with
that PIN, finds the pending pairing through `/api/pin` and submits the PIN for it there, and
requires both Sunshine and Moonlight to state the pairing. Last, it starts `moonlight stream` of
the application `Desktop` with the platform `fake`, which decodes nothing, waits until the log of
Sunshine states that the encoder of the video runs for the session, `Minimum FPS target set to`,
and that the audio of the sound server of alice is encoded, `Opus initialized`, which Sunshine
states only once it records from that server, streams for two seconds, ends Moonlight, and waits
until the log states `CLIENT DISCONNECTED`. It reports each on the serial console. The step fails
unless the console states the last report within 20 seconds from the start of its boot, or as soon as
greetd reports an error, and then shows the output of the session of alice from the disk.
