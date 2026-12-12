# Bitwarden

The adapter `bitwarden` of the port `flavors.(flavor).applications.passwords`: the client
of Bitwarden in the profile of the person. A person with a graphical session,
`flavors.(flavor).session.desktop`, has the desktop client `bitwarden`, the package
`packages.desktop` of its settings, `bitwarden-desktop` by default, and a person without one the
client of the command line, `bw`, the package `packages.command_line`, `bitwarden-cli` by default.
The package of the desktop client takes no arguments of its own, so the `argument_package` of
`platform.applications` starts it with the `chromium_arguments` for the display protocol of that
desktop, and on Wayland it runs as a client of Wayland and never through XWayland. The vault of the
desktop client, `.config/Bitwarden`, is a directory of the home kept across starts.
