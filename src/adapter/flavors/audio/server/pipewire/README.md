# Pipewire

The adapter `pipewire` of the port `flavors.(flavor).audio.server`: what the machine gives the
pipewire of every account. Its setting `package`, the pipewire of nixpkgs by default, gives the
sound devices their rules; its interface offers the `protocols` it serves and no package. It offers its realization in the channels `devices` and `root` of the
interface linux: the rules of that package for the sound devices, and `alsa-utils`, the tools of
the sound of the kernel. The
adapter needs the realtime priority of the flavor, `flavors.(flavor).security.realtime_priority`,
from which the pipewire of every account requests the realtime scheduling of its threads.

The server itself, its services, its clock, its configuration of ALSA and the libraries of JACK
belong to the role `flavors.(flavor).session.audio`, one for every account.

Its interface states the protocols `pulseaudio`, `alsa` and `jack`, all of which pipewire serves
to its clients.
