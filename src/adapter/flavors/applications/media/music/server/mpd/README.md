# Mpd

The adapter `mpd` of the port `flavors.(flavor).applications.media.music.server`: the Music Player
Daemon as a service of the user. mpd plays the place `music` of the directories of the person, keeps
its database, its state, its stickers and its playlists in `.config/mpd`, which persists across a
boot of an ephemeral root, and plays through one output alone, so no song plays twice: the first
protocol of the audio server of the machine, `flavors.(flavor).audio.server`, that mpd knows,
`pipewire`, `pulseaudio`, `alsa` or `jack`, fills `foreign_code/output.conf`, and without an audio
server mpd chooses its output itself. It listens on the socket `${XDG_RUNTIME_DIR}/mpd/socket` in
the runtime directory of the user alone, never on a port of the network, and `MPD_HOST` names that
socket, so every client of mpd in the session of that user finds it.

Every other setting keeps the behaviour of mpd until the person states it:

- `visualizer`, absent by default: a second output into the pipe `.config/mpd/fifo` in its `format`,
  `44100:16:2` by default, which the players of music read for their visualizer.
- `library`: its `update`, `manual` by default, or `automatic`, which updates the database when the
  directory changes.
- `announcement`: `presence` by default, so mpd announces itself through zeroconf where the machine
  runs a discovery, `flavors.(flavor).network.names.discovery`, or `absence`. Without a discovery,
  mpd announces nothing.
- `media_control`: `absence` by default, or `presence`, which runs mpd-mpris beside mpd, so the
  desktop controls it on the session bus through MPRIS.

`foreign_code/mpd.conf` is the configuration with the home, the name of the user and the runtime
directory left open, since only the running session knows them, and `foreign_code/visualizer.conf`
is the output of the visualizer. The program `music-server` of the service fills them in at every
start, writes the result into `$XDG_RUNTIME_DIR/mpd/mpd.conf` and starts mpd with it.

Its interface offers the library with its directory relative to the home, the socket, and the pipe
of the visualizer where there is one, each in the variables of the session, `${XDG_RUNTIME_DIR}` and
`$HOME`.
