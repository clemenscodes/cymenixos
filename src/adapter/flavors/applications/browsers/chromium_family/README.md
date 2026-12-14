# The family of Chromium

The family `chromium_family`: what every browser of the family of Chromium shares, `chromium` and
`brave` of the port `flavors.(flavor).applications.browsers`, so no adapter knows another, no helper
exists twice and the platform knows no browser. Every adapter reads it from
`cymenixos.tree.families."flavors/applications/browsers/chromium_family"`. Its `declaration`, in
`declaration`, is a function of the `name` of its adapter and of its `distribution`: the `package` it installs by default, the `browser_package` that takes a package and
the text of its command line and yields the browser, the `features` the distribution turns on and
off, its `command`, its `desktop_entry`, its `window_class` and its `directories`, the
`configuration` of the browser and the paths that persist. It yields the `kernel_interfaces`, the
`realizations`, the `dependencies`, the `settings` and the `implementation` of the adapter.

The settings are the `package`, which takes the place of that of the distribution, the
`command_line` with its `arguments` and its `features`, whose `activations` and `deactivations`
are by default those of the distribution, so a declaration replaces them, the `extensions`, the
identifiers of the extensions of its extension store, none by default, the `extension_store`,
whose `address` is the address of updates that installs them, by default that of the Chrome Web
Store, and the `dictionaries`, by default the dictionary of the language of the region of its
user, where Chromium offers it. The region is a concern: the exception `region` of the node of the
browsers is laid over it, so a stated `language.tag` selects another dictionary, and a `presence`
of `absence` declines the region, which leaves the browser without a dictionary of the region.

The browser starts with the `arguments` of the family `chromium_runtime`: its arguments, the
features of its settings, and the arguments of the display protocol of the desktop of its user,
where the user has one. A dark theme of the appearance, with the exception of its node laid over it,
adds `--force-dark-mode`. An argument that names features itself is an error at
`adapters.<name>.command_line.arguments`, and a wrapper that probes `/run/wrappers` is an error at
`adapters.<name>.package`. Every extension is a file below `External Extensions` of its
configuration, which installs it from the address of its extension store, every dictionary a file
below `Dictionaries`, and the paths of its distribution persist. Where the node names it in
`default_browser`, the browser states its command in `BROWSER`. Its interface names its command, the
media types of the web of `web_media_types` of `platform.applications` and whether it is the
default, and it offers the desktop entry and the window class of its distribution beside its
command in the channel `applications` of the interface `linux`.

It supports the interface `linux` of the kernel and offers the programs, the variables, the files
and the persistence of the home of its user in the channel `home` of the interface `linux`.
