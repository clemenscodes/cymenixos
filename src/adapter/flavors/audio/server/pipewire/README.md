# Pipewire

The adapter `pipewire` of the port `flavors.(flavor).audio.server`: what the machine gives the
pipewire of every person. Its setting `package`, the pipewire of nixpkgs by default, is the
`package` of its interface, and the device manager receives the rules of that package for the
sound devices, and the hierarchy receives `alsa-utils`, the tools of the sound of the kernel. The
adapter needs the realtime priority of the flavor, `flavors.(flavor).security.realtime_priority`,
from which the pipewire of every person requests the realtime scheduling of its threads.

The server itself, its services, its clock, its configuration of ALSA and the libraries of JACK
belong to the adapter `pipewire` of the role `flavors.(flavor).session.audio`, one for every
person.

Its interface states the protocols `pipewire`, `pulseaudio`, `alsa`
and `jack`, all of which pipewire serves.
