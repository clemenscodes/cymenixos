# Btop

The adapter `btop` of the port `flavors.(flavor).applications.monitoring.resources`: btop
of its `package` among the programs of the account. Its file `.config/btop/btop.conf`, filled from
`foreign_code/btop.conf`, sets `vim_keys` from the style of the key bindings of the keyboard of
the flavor, bound with the exception the node states in `input.keyboard`, `True` for `vim_style`
and `False` for `standard_style`, and leaves it to btop where no style is stated.

Where the flavor has a theme, `foreign_code/palette.theme`, filled with its palette, is
`.config/btop/themes/palette.theme`, and `btop.conf` makes it the theme of btop. Without one, btop
shows its theme `Default`. The theme colors the boxes with the accent, the success and the warning,
and every meter from the success over the warning to the error.

The theme it reads is the theme of the flavor, in which the exception of the appearance of its node
replaces every field it states, through `core.concern`, so an account states another theme for
btop alone at the node of the role or in `preferences`.

Its interface offers its `application`, the command of the program of its setting `package`, and
in `default_selection` whether it is the default monitor the node names.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `btop.desktop`, in the channel `applications`, beside its
command.
