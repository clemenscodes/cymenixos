# Selection

The port `flavors.(flavor).session.shell.selection`, an `Option` of a list of adapters: every
program that selects a line among many, side by side, bound to the keys of the history and the
completion of every interactive shell, which its node selects by name in `adapter`, such as
`adapter = [ "fzf" ];`.

Every tool reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one, and the setting `appearance` of the port is the exception of the
appearance of `core.appearance` for the tools of the selection alone, which every adapter lays over
the theme through `core.concern`.
