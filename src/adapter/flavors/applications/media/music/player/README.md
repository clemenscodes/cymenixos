# Player

The port `flavors.(flavor).applications.media.music.player`: the programs with which an account
browses the music library and controls the server that plays it, a list of adapters side by side:
its node selects them by their names in `adapter`, such as `adapter = [ "ncmpcpp" ];`, and retains the
settings of each under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Every player reads every server of music, the port
`flavors.(flavor).applications.media.music.server`, as a map, and controls its default server, so a
player without one is an error at its location.
