# Appearance

The structures that the roles of the appearance and every role that reads the appearance share.
`mode` is the type of the mode of a theme, `dark_mode` or `light_mode`. `structures.palette` is the palette of a theme, every color a
program reads by its role, from `background` to `highlight`, among them the `surface`, the raised
background of a toolbar, a tab strip or an input field, apart from the `background` and the
`selection`, and the `hint`, a text fainter than the `subtext`, such as the label of
an inactive tab, and the `overlay`, a translucent color in the form `#rrggbbaa` that dims what a
surface on top of it covers, such as the screen outside a selection, with the `states` `error`,
`success` and `warning`, and the colors of a `terminal`:
the eight `regular_colors` and the eight `bright_colors`, `black`, `red`, `green`, `yellow`,
`blue`, `magenta`, `cyan` and `white`, the `borders` of its windows and its `tabs`, each the
`focus` of the window that has the focus and the `rest` of every window beside it, and its
`marks`, a list of the colors that mark text. `structures.shape` is the shape of the surfaces of a
theme, its `corner_radius` in pixels or none, which a program then retains as its own.
`structures.font` is the interface of the font of a use, its `family`, its `size`, the `package` of
its files, the `file` of its regular outline in that package, which a program that renders its own
glyphs, such as a bootloader, converts, and its `features`: its `ligatures` and its `icons`, the
glyphs of icons of Nerd Fonts, each a boolean. `structures.font_settings` are the settings of the
port of a use, its `size`, `12` by default.

`structures.exception` is the exception of the appearance that a role states where its program
differs from every other program of its user, such as a monospaced font of 14 points for the
terminal alone. Every field of it is optional and left out by default: the `theme` by its `name`,
its `mode`, every color of its `palette` down to a single color of the terminal or its list of
marks, and its `shape`, the `cursor` by its `name` and its `size`, the
`icons` by their `name`, and the `fonts` of every use, `text`, `monospace`, `symbols` and `serif`, each by
its `family` and its `size`. The `theme`, the `cursor`, the `icons` and every font are options, an
empty exception by default: `null`, such as `fonts.monospace = null`, declines the concern for the
role, so its program retains its native look while the flavor states the concern, and `concern`
yields no value for it. A role port that reads the appearance states it as
its setting `appearance`, and its adapter binds it with the interface it reads through
`concern`.

`palette_text` takes a palette and a template and fills every placeholder of a color with the
color of the palette: `@background@`, `@foreground@`, `@accent@`, `@selection@`, `@surface@`,
`@border@`, `@shadow@`, `@subtext@`, `@hint@`, `@highlight@`, `@overlay@`, `@error@`, `@success@` and `@warning@`, and the colors of
the terminal, `@regular_black@` to `@regular_white@`, `@bright_black@` to `@bright_white@`,
`@border_focus@`, `@border_rest@`, `@tab_focus@` and `@tab_rest@`; a placeholder a template does
not contain reads no color, so a palette without a terminal fills every other. Every role renders
the format of its program from the palette through it, so no role repeats the placeholders.

`shared_interface` takes the interfaces of a role by the name of every user, as a port of the
machine reads a role through `type.map`, and yields the interface every user shares, or `null`
where the users differ or no user has one, so a program of the machine, such as a greeter or the
fonts of the machine, follows the users where they agree and retains its own where they do not.

`font_adapter` is the one constructor of an adapter of a font: it takes the `port` of a use, the
`name` of the adapter, the `family` of the font, the `package` that is the default of its setting
`package`, the `file` of its regular outline relative to that package and its `features`, and
yields the adapter whose interface offers that family, the size of the port, the package of its
settings, the file inside that package and the features.

`nearest_color` takes a map from names to colors in the form `#rrggbb` and a color of that form,
and yields the name of the color whose red, green and blue come closest to those of the color, by
the sum of the squares of their differences, the first name in order where two are as close. Every
adapter that offers a fixed set of named colors, such as the folders of an icon theme or the accents
of a toolkit, picks its name from a color of the palette through it, so no adapter retains a copy of
its own.
