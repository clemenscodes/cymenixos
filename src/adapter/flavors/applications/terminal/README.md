# Terminal

The port `flavors.(flavor).applications.terminal`, an `Option` and a role: the emulators of the
terminal of a user, a list of adapters side by side: its node selects them by their names in
`adapter`, such as `adapter = [ "kitty" ];`, and retains the settings of each under `adapters.<name>`,
and every adapter it selects is an instance of its own at `adapters.<name>`.

Its setting `default_terminal` names one of the adapters it selects, or none: the terminal that
another role starts, such as the file chooser of the manager of files. Every adapter states in the
field `default_selection` of its interface whether it is that one, and where the node selects one adapter
alone and names none, that adapter is the default. A port that needs it reads the port as a map from
the name of every adapter to its interface and takes the default through `module_system.selection`.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the terminals of one user. The interface of every terminal is a tool of `core.applications`: the
command that starts it, the media types it opens and whether it is the default. An adapter for Linux
offers its desktop entry and the class of its window in the channel `applications`, and the class
of its window to the desktop in `terminals` of the channel `desktop`, both beside its command.

Every terminal reads the theme, the monospace font and the symbols font of the appearance of its
user, `flavors.(flavor).appearance.theme`, `flavors.(flavor).appearance.fonts.monospace` and
`flavors.(flavor).appearance.fonts.symbols`, each where the flavor has one. Its setting `appearance` is the exception of the appearance for the terminals of
the node, such as `appearance.fonts.monospace.size = 14`, which every adapter lays over the concern
it reads.

Its settings `bell.audio`, a boolean, states whether the terminal rings its bell
aloud, `confirmation.closing` whether closing a window asks first, and `scrollback.lines` how many
lines the terminal retains above the screen; a setting left out stays with the program.
