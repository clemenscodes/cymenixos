# Discord

The adapter `discord` of the port `flavors.(flavor).applications.chat.clients`: the `package` of
its settings, Discord by default, in the home of its user, started with the `chromium_arguments` of
`platform.applications`: the `arguments` of its `command_line`, the `features` it turns on and
off, none by default, and the arguments of the display protocol of the desktop of its user,
`flavors.(flavor).session.desktop`, where the user has one, so on Wayland it runs as a client of
Wayland and never through XWayland. Every feature it turns on is named in one switch, since a
program of Chromium keeps only the last of several switches of one kind, and a capture of the
screen through PipeWire is the feature `WebRTCPipeWireCapturer`. Its package is the one the
platform patches, which names no path of NixOS, and takes its command line as `commandLineArgs`.
`.config/discord` persists on a machine whose root is erased at every start. Its interface names
`discord`, its desktop entry and the links of Discord it opens.

Where its user has a theme of the appearance, `flavors.(flavor).appearance.theme`, with the
exception `appearance` of the node of the clients laid over it, a dark mode adds
`--force-dark-mode` to its command line, and where its user has a region, `flavors.(flavor).region`,
with the exception `region` of the node laid over it, `--lang` names the tag of its language. An
exception whose `presence` is `absence` declines its concern, so Discord keeps its own look or
language.
