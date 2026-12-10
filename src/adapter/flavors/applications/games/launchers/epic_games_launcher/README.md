# Epic Games Launcher

The adapter `epic_games_launcher` of the port
`flavors.(flavor).applications.games.launchers.(launcher)`: the native Epic Games Launcher for Linux
of Epic Games, in the home of its user, from its `package`. Its interface names `EpicGamesLauncher`,
its desktop entry and the links `com.epicgames.launcher` it opens. The launcher keeps its library,
GE-Proton for the games of Windows and its login below `.local/share/com.epicgames.eglv2`, which
persists on a machine whose root is erased at every start, and installs every game into `Games`, the
place `games` of the directories of the person. Without a store of secrets that the keyring library
of the launcher finds, it seals its login in `auth.json` with a key derived from `/etc/machine-id`,
so the login opens after a start only where that identifier stays the same, as the setting
`machine_identifier` of the adapter `dbus` declares it.
