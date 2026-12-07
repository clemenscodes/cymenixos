# GTK

The adapter `gtk` of the port `flavors.(flavor).appearance.toolkits.(toolkit)`: the look of every
program of GTK 2, 3 and 4 of its user, from the theme, the cursor, the icons and the font of text
of the appearance, each an option, with the exception of the appearance of its node laid over each
through `core.concern`. The files `settings.ini` below `.config/gtk-2.0`, `.config/gtk-3.0` and
`.config/gtk-4.0` name the cursor and its size, the theme of icons and the font of text with its
size, and prefer a dark theme unless the theme is light. Where the user has a theme,
`foreign_code/gtk.css`, filled with the palette of the theme, is `gtk.css` below `.config/gtk-3.0`
and `.config/gtk-4.0`, so every program of GTK 3 and 4 shows the colors of the theme on the theme
GTK brings itself. Without a theme, every program of GTK shows the theme GTK brings itself.
Its setting `widget_theme`, none by default, is a theme of the widgets of GTK with its `name` and
its `package`, such as `Colloid-Dark-Catppuccin` from `colloid-gtk-theme` with the tweak
`catppuccin`: the user gains the package, and its name is `gtk-theme-name` of every
`settings.ini` and `gtk-theme` in dconf, so every program of GTK, the prompter of gcr as well, draws
its widgets in that theme.
`GTK2_RC_FILES` names the settings of GTK 2 in the home of its user, and where the user has a
desktop, `GDK_BACKEND` prefers the protocol of its display: Wayland with X11 as its fallback, or
X11 alone.

After the placement of the home, the step `gtk_interface` writes every stated value, the font, the
cursor, the theme of icons, the size of the cursor and the scheme of colors, dark or light as the
mode of the theme, into the settings of the interface in dconf, which the portal of GTK reads,
through a bus of its own, configured by `foreign_code/activation_bus.conf` to listen below `/tmp`,
since the runtime directory of the account does not exist yet while the machine starts, one value
after the other through `dconf-interface-writer`, so the bus and the service of dconf start once.
Its daemon starts through `activation-bus-daemon` with `--syslog-only`, so the start of the service
of dconf reaches the system log alone and never the output of the activation.
The user gains the icons of hicolor, dconf and an entry for zenity, the dialogs of GTK.
