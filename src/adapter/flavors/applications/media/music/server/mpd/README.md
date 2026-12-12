# Mpd

The adapter `mpd` of the port `flavors.(flavor).applications.media.music.server`: the
Music Player Daemon and mpd-mpris as services of the user. mpd plays the place `music` of the
directories of the person, keeps its database, its state, its stickers and its playlists in
`.config/mpd`, which persists across a boot of an ephemeral root, updates the database when the
directory changes, offers no service through zeroconf, and plays through PipeWire alone, so no song
plays twice, with a second output into the pipe `.config/mpd/fifo` for a visualizer. It listens on the socket `${XDG_RUNTIME_DIR}/mpd/socket` in the runtime directory of
the user alone, never on a port of the network, and `MPD_HOST` names that socket, so every client of
mpd in the session of that user finds it.

`foreign_code/mpd.conf` is the configuration with the home, the name of the user and the runtime
directory left open, since only the running session knows them. The program `music-server` of the
service fills them in at every start, writes the result into `$XDG_RUNTIME_DIR/mpd/mpd.conf` and
starts mpd with it. mpd-mpris offers the player on the session bus through MPRIS, so the desktop
can control it.

Its interface offers the library with its directory relative to the home, and the socket and the
pipe of the visualizer, each in the variables of the session, `${XDG_RUNTIME_DIR}` and `$HOME`.
