# GTK

The adapter `gtk` of the port `flavors.(flavor).appearance.toolkits.(toolkit)`: the look of every
program of GTK 2, 3 and 4 of its user, from the theme, the cursor and the font of text of the
appearance, each an option, with the exception of the appearance of its node laid over each
through `core.concern.binding`. The files `settings.ini` below `.config/gtk-2.0`, `.config/gtk-3.0`
and `.config/gtk-4.0` name the cursor and its size and the font of text with its size, and prefer a
dark theme unless the theme is light. Where the user has a theme, `foreign_code/gtk.css`, filled
with the palette of the theme, is `gtk.css` below `.config/gtk-3.0` and `.config/gtk-4.0`, so every
program of GTK 3 and 4 shows the colors of the theme on the theme GTK brings itself. Without a
theme, every program of GTK shows the theme GTK brings itself. `GTK2_RC_FILES` names the settings
of GTK 2 in the home of its user, and where the user has a desktop, `GDK_BACKEND` prefers the
protocol of its display: Wayland with X11 as its fallback, or X11 alone.

After the placement of the home, a step for each stated value writes the font, the cursor and its
size and the scheme of colors, dark or light as the mode of the theme, into the settings of the
interface in dconf, which the portal of GTK reads, through a bus of its own. The user gains the
icons of hicolor, dconf and an entry for zenity, the dialogs of GTK.
