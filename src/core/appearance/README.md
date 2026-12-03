# Appearance

The structures that the roles of the appearance and every role that reads the appearance share.
`mode` is the type of the mode of a theme, `dark_mode` or `light_mode`. `structures.palette` is
the palette of a theme, every color a program reads by its role, from `background` to
`highlight`, with the `states` `error`, `success` and `warning`, and the colors of a `terminal`:
the eight `regular_colors` and the eight `bright_colors`, `black`, `red`, `green`, `yellow`,
`blue`, `magenta`, `cyan` and `white`, the `borders` of its windows and its `tabs`, each the
`focus` of the window that has the focus and the `rest` of every window beside it, and its
`marks`, a list of the colors that mark text. `structures.font` is the
interface of the font of a use, its `family`, its `size` and the `package` of its files, and
`structures.font_settings` the settings of the port of a use, its `size`, `12` by default.

`structures.exception` is the exception of the appearance that a role states where its program
differs from every other program of its user, such as a monospaced font of 14 points for the
terminal alone. Every field of it is optional and left out by default: the `theme` by its `name`,
its `mode` and every color of its `palette` down to a single color of the terminal or its list of
marks, the `cursor` by its `name` and its `size`, the
`icons` by their `name`, and the `fonts` of every use, `text`, `monospace` and `symbols`, each by
its `family` and its `size`. A role port that reads the appearance states it as
its setting `appearance`, and its adapter binds it with the interface it reads through
`concern`.

`palette_text` takes a palette and a template and fills every placeholder of a color with the
color of the palette: `@background@`, `@foreground@`, `@accent@`, `@selection@`, `@border@`,
`@shadow@`, `@subtext@`, `@highlight@`, `@error@`, `@success@` and `@warning@`, and the colors of
the terminal, `@regular_black@` to `@regular_white@`, `@bright_black@` to `@bright_white@`,
`@border_focus@`, `@border_rest@`, `@tab_focus@` and `@tab_rest@`; a placeholder a template does
not contain reads no color, so a palette without a terminal fills every other. Every role renders
the format of its program from the palette through it, so no role repeats the placeholders.

`font_adapter` is the one constructor of an adapter of a font: it takes the `port` of a use, the
`name` of the adapter, the `family` of the font and the `package` that is the default of its
setting `package`, and yields the adapter whose interface offers that family, the size of the port
and the package of its settings.
