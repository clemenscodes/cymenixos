# Epic Games Launcher

The adapter `epic_games_launcher` of the port
`flavors.(flavor).applications.games.launchers.(launcher)`: the native Epic Games Launcher for Linux
of Epic Games, in the home of its user, from its `package`, or else from its own package, which
receives the `session_variables` of the keyboard of the flavor, `flavors.(flavor).input.keyboard`,
which the adapter reads itself where the flavor has one, as its `keyboard_variables`, each a default
of the wrapper of the launcher, so Wine reads the layouts of the keyboard the flavor names. Its interface names `EpicGamesLauncher`
and the links `com.epicgames.launcher` it opens. The launcher retains its library,
GE-Proton for the games of Windows and its login below `.local/share/com.epicgames.eglv2`, which
persists on a machine whose root is erased at every start, and installs every game into `Games`, the
location `games` of the directories of the account. Without a store of secrets that the keyring library
of the launcher finds, it seals its login in `auth.json` with a key derived from `/etc/machine-id`,
so the login opens after a start only where that identifier stays the same, as the setting
`machine_identifier` of the adapter `dbus` declares it.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `epic-games-launcher.desktop`, in the channel `applications`, beside its
command.
