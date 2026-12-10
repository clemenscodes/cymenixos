# The family of Chromium

What every browser of the family of Chromium shares, so no adapter knows another and no helper
exists twice. It is a function of `cymenixos`, then of the `name` of its adapter and of its
`distribution`: the `package` it installs by default, the `browser_package` that takes a package
and the text of its command line and yields the browser, the `features` the distribution turns on
and off, its `command`, its `desktop_entry` and its `directories`, the `configuration` of the
browser and the paths that persist. It yields the `receivers`, the `dependencies`, the `settings`
and the `implementation` of the adapter.

The settings are the `package`, which takes the place of that of the distribution, the
`command_line` with its `arguments` and its `features`, the `extensions`, by default uBlock Origin,
Bitwarden, the Catppuccin icons for GitHub, Refined GitHub, Eternl, Vimium, the removal of the
Shorts of YouTube, the dislikes of YouTube and the Angular DevTools, and the `dictionaries`, by
default the dictionary of the language of the region of its user, where Chromium offers it.

The browser starts with the `chromium_arguments` of `platform.applications`: its arguments, the
features of its settings joined to those of its distribution, and the arguments of the display
protocol of the desktop of its user, where the user has one. A dark theme of the appearance, with
the exception of its node laid over it, adds `--force-dark-mode`. An argument that names features
itself is an error at `adapters.<name>.command_line.arguments`, and a wrapper that probes
`/run/wrappers` is an error at `adapters.<name>.package`. Every extension is a file below
`External Extensions` of its configuration, which installs it from the Chrome Web Store, every
dictionary a file below `Dictionaries`, and the paths of its distribution persist. Where the node
names it in `default_browser`, the browser states its command in `BROWSER`. Its interface names its
command, its desktop entry, the media types of the web and whether it is the default.
