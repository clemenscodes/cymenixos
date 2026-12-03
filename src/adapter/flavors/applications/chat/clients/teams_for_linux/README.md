# Teams for Linux

The adapter `teams_for_linux` of the port `flavors.(flavor).applications.chat.clients.(client)`:
Teams for Linux, the client of Microsoft Teams, in the home of its user. Its package takes no
arguments of its own, so the `argument_package` of `platform.applications` starts it with the
`chromium_arguments` for the display protocol of the desktop of its user,
`flavors.(flavor).session.desktop`, where the user has one, and on Wayland it runs as a client of
Wayland and never through XWayland. `.config/teams-for-linux` persists on a machine whose root is
erased at every start. Its interface names `teams-for-linux`, its desktop entry and the links of
Teams it opens.
