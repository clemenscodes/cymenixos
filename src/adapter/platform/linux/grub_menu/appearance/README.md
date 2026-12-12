# Appearance

The look of the menu of GRUB: its font with the graphics modes it switches to, its background
image, its `colors` and its theme, as the commands at the top of the menu and the steps of the transition that
copy each file below the boot directory, where GRUB reads it.

It receives the `theme` and the monospace `font` of the flavor, each none where the flavor states
none or the appearance declines it. Where the settings state no `font`, its part `font` turns the
`file` of the monospace font into the font of GRUB at its `size`. Where the settings state neither
a `menu_theme` nor a colour, the theme of the menu is `foreign_code/theme.txt` filled with the
palette of the theme: the background of the screen, the colour of the entries, the accent of the
selected entry and the subtext of the time left. A stated font, colour or `menu_theme` always
wins.

GRUB for coreboot builds the font, the graphical terminal and its video into its kernel and ships
no module of them, so the menu loads those modules only on other platforms, and `vbe` only on the
platform `pc`. A firmware that keeps its menu on a serial line, the flash of coreboot and the
payload of the gates, exports `serial_terminal` as `present`, and the menu then writes to the
graphical terminal and the serial line together instead of leaving the serial line.

The setting `colors` states `normal` and `highlight` of the text and `menu.normal` and
`menu.highlight` of the box of the menu, each a pair of GRUB such as `white/blue`, as
`color_normal`, `color_highlight`, `menu_color_normal` and `menu_color_highlight`. Each is nothing
by default, so GRUB keeps its own colour, and the background image changes no colour.
