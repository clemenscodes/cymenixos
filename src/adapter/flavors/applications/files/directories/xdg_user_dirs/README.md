# Xdg user dirs

The adapter `xdg_user_dirs` of the port `flavors.(flavor).applications.files.directories`: the
directories of the home in the form of XDG, and the base directories of XDG. It translates the name
of every directory of the port into its variable: `desktop` into `XDG_DESKTOP_DIR`, `downloads`
into `XDG_DOWNLOAD_DIR`, `public_share` into `XDG_PUBLICSHARE_DIR` and `XDG_PUBLIC_DIR`,
`screenshots` into `XDG_SCREENSHOT_DIR`, `wallpapers` into `XDG_WALLPAPER_DIR`, `vector_graphics`
into `XDG_SVG_DIR`, `disk_images` into `XDG_ISO_DIR`, `notes` into `XDG_NOTE_DIR`, `programs` into
`XDG_BIN_HOME`, and every name it does not know, such as `games`, into `XDG_GAMES_DIR`. A
collection without a path takes the path of XDG, `.local/bin` for the `programs` and `.local/src`
for the `sources`, and one it knows no path for is left out.

`.config/user-dirs.dirs` names every location of the port, and `.config/user-dirs.conf` retains
`xdg-user-dirs-update` from changing them. A variable of the session names every location and every
collection, and the directories of the cache, the configuration, the data and the state,
`XDG_CACHE_HOME`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME` and `XDG_STATE_HOME`, each by its absolute
path below the home of the user, since the file of the variables expands no `$HOME`. Every
directory exists, created once where two names share its path, unless one of the `contents` of the
port writes a tree at its path, such as the wallpapers. Every location is a directory of the home retained
across starts.

The `paths` of its interface also name every directory the package managers of the account offer in
the `collections` of their interface, which their dependency `package_managers` of the port
reads, and which another role retains: xdg_user_dirs neither
creates such a directory nor names it in a variable, since its role writes it itself, and a location or
a collection the account states retains its path over an offered directory of the same name.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
