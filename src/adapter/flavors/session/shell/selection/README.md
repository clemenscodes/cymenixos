# Selection

The port `flavors.(flavor).session.shell.selection`: the program that selects a line among many,
bound to the keys of the history and the completion of every interactive shell.

It reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where the
flavor has one, and its setting `appearance` is the exception of the appearance of
`core.appearance` for it alone, which its adapter lays over the theme through `core.concern.binding`.
