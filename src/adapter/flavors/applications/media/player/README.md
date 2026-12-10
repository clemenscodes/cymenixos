# Player

The port `flavors.(flavor).applications.media.player`: the programs that play the videos of a person
and open every kind of video they name, a list of adapters side by side: its node selects them by
their names in `adapter`, such as `adapter = [ "mpv" ];`, and keeps the settings of each under
`adapters.<name>`, and every adapter it selects is an instance of its own at `adapters.<name>`.

Its setting `default_player` names one of the adapters it selects, or none: the player that another
role opens a video in, such as the manager of files. Every adapter states in the field `default` of
its interface whether it is that one, and where the node selects one adapter alone and names none,
that adapter is the default. A port that needs it reads the port as a map from the name of every
adapter to its interface and takes the default through `module_system.selection`.

Every player reads the theme of the appearance of its user through the port
`flavors.(flavor).appearance.theme`, where the flavor states one, and its setting `appearance`
states an exception of the appearance for the players alone, such as another file of a theme, which
a flavor or the preferences of a user state at the node and never under `adapters`.
