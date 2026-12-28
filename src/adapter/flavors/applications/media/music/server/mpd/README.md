# Mpd

The adapter `mpd` of the port `flavors.(flavor).applications.media.music.server`: the Music Player
Daemon as a service of the user. mpd plays the location `music` of the directories of the account, retains
its database, its state, its stickers and its playlists in `.config/mpd`, which persists across a
boot of an ephemeral root, and plays through one output alone, so no song plays twice: the first
protocol of the audio server of the machine, `flavors.(flavor).audio.server`, that mpd knows,
`pulseaudio`, `alsa` or `jack`, fills `foreign_code/output.conf`, and without an audio
server mpd chooses its output itself. It listens on the socket `${XDG_RUNTIME_DIR}/mpd/socket` in
the runtime directory of the user alone, never on a port of the network, and `MPD_HOST` names that
socket, so every client of mpd in the session of that user finds it.

Every other setting retains the behaviour of mpd until the account states it:

- `visualizer`, absent by default: a second output into the pipe `.config/mpd/fifo` in its `format`,
  `44100:16:2` by default, which a player of music reads for its visualizer from the source of its own settings.
- `library`: its `update_automation`, `false` by default, or `true`, which updates the database when the
  directory changes.
- `announcement`: `true` by default, so mpd announces itself through zeroconf where the machine
  runs a discovery, `flavors.(flavor).network.names.discovery`, or `false`. Without a discovery,
  mpd announces nothing.
- `media_control`: `false` by default, or `true`, which runs mpd-mpris beside mpd, so the
  desktop controls it on the session bus through MPRIS.

`foreign_code/mpd.conf` is the configuration with the home, the name of the user and the runtime
directory left open, since only the running session knows them, and `foreign_code/visualizer.conf`
is the output of the visualizer. The program `music-server` of the service fills them in at every
start, writes the result into `$XDG_RUNTIME_DIR/mpd/mpd.conf` and starts mpd with it.

Its interface offers the library with its directory relative to the home and the socket, each in
the variables of the session, `${XDG_RUNTIME_DIR}` and
`$HOME`.

It requires the directories of the account, `flavors.(flavor).applications.files.directories`, as a
dependency of its own, since the port leaves them optional; a flavor that chooses it without them
is an error of the evaluation.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.

For the check of a machine, its home offers in its `probes` the probe `music_server`, which passes
while mpd runs for the account.
