# Teams for Linux

The adapter `teams_for_linux` of the port `flavors.(flavor).applications.chat.clients`: the
`package` of its settings, Teams for Linux, the client of Microsoft Teams, by default, in
the home of its user. Its package takes no arguments of its own, so the `argument_package`
of `platform.applications` starts it with the `arguments` of the family `chromium_runtime`: the `arguments` of its
`command_line`, the `features` it turns on and off, none by default, and the arguments of
the display protocol of the desktop of its user, `flavors.(flavor).session.desktop`, where
the user has one, and on Wayland it runs as a client of Wayland and never through XWayland.
`.config/teams-for-linux` persists on a machine whose root is erased at every start. Its interface
names `teams-for-linux` and the links of Teams it opens.

Where its user has a theme of the appearance, `flavors.(flavor).appearance.theme`, with the
exception of its own setting `appearance` laid over it,
`.config/teams-for-linux/config.json` makes it follow the theme of the system, and a dark mode adds
`--force-dark-mode` to its command line. Where its user has a region, `flavors.(flavor).region`,
with the exception of its own setting `region` laid over it, the file names the tag of its language as the
language of its spelling. Its own setting `notifications`, `false`, turns its notifications off,
and `true` sends them through Electron to the service of the notifications,
`flavors.(flavor).session.desktop.notifications`, or to a panel of the desktop that serves them,
where its user has either. An exception that is `null` declines its concern, and
without any of them Teams for Linux receives no file and retains the behaviour of its program.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `teams-for-linux.desktop`, in the channel `applications`, beside its
command.
