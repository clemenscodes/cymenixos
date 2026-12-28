# GTK

The adapter `gtk` of the port `flavors.(flavor).appearance.toolkits.(toolkit)`: the look of every
program of GTK 2, 3 and 4 of its user, from the theme, the cursor, which it reads itself since the
port reads no cursor, the icons, the font of text and
the monospaced font of the appearance, each an option, with the exception of the appearance of its node laid over each
through `core.concern`. The files `settings.ini` below `.config/gtk-2.0`, `.config/gtk-3.0` and
`.config/gtk-4.0` name the cursor and its size, the theme of icons and the font of text with its
size, and, where the user has a theme, prefer a dark theme unless the theme is light; without a
theme they prefer nothing, so GTK retains its own choice. Where the user has a theme,
`foreign_code/gtk.css`, filled with the palette of the theme, is `gtk.css` below `.config/gtk-3.0`
and `.config/gtk-4.0`, so every program of GTK 3 and 4 shows the colors of the theme on the theme
GTK brings itself. Without a theme, every program of GTK shows the theme GTK brings itself.
Its setting `widget_theme` states a theme of the widgets of GTK by its `names`, one for each mode
of a theme, `dark_mode` and `light_mode`, each none by default, and its `packages`, none by
default, such as `Colloid-Dark-Catppuccin` for `dark_mode` from `colloid-gtk-theme` with the tweak
`catppuccin`: the user gains the packages, and the name for the mode of the theme of the
appearance, `light_mode` without a theme, as GTK is light by itself, is `gtk-theme-name` of every
`settings.ini` and `gtk-theme` in dconf, so every program of GTK, the prompter of gcr as well, draws
its widgets in that theme; without a name for that mode, GTK draws its own.
`GTK2_RC_FILES` names the settings of GTK 2 in the home of its user, and where the user has a
desktop, `GDK_BACKEND` prefers the protocol of its display: Wayland with X11 as its fallback, or
X11 alone.

After the publication of the home, one invocation of its activation writes every stated value, the font, the
monospaced font as `monospace-font-name`, the cursor, the theme of icons, the size of the cursor,
the scheme of colors, dark or light as the mode of the theme, and, where the user has a theme, the accent
of GNOME nearest to the `accent` of the palette of the theme as `accent-color`, through
`core.appearance.nearest_color` over the colors libadwaita gives the accents GNOME names, `blue`
`#3584e4`, `teal` `#2190a4`, `green` `#3a944a`, `yellow` `#c88800`, `orange` `#ed5b00`, `red`
`#e62d42`, `pink` `#d56199`, `purple` `#9141ac` and `slate` `#6f8396`, so GTK knows no name of a
theme, into the settings of the interface in dconf, which the portal of GTK reads,
one value after the other through `dconf-interface-writer`, inside the private session bus that
`session.private_bus` of the interface of the message bus of its flavor runs with dconf as the
package whose service it starts, so the bus and the service of dconf start once and the adapter
knows no program of the bus. The adapter depends on the message bus as an option: in a flavor
without one, no invocation writes into dconf, and every program of GTK reads the files of its settings
alone.
The user gains the icons of hicolor, dconf and an entry for zenity, the dialogs of GTK. Its
`portal`, `xdg-desktop-portal-gtk` by default, is the backend `gtk` it offers in the channel
`portals` for every desktop, so no machine names it; without one, it offers none.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `home` and `portals` of that interface, each a list of values
in the structure of its channel.
