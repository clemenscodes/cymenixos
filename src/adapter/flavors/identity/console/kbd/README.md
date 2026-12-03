# Kbd

The adapter `kbd` of the port `flavors.(flavor).identity.console`. It loads the `layout` of the
`keyboard` of the port into the console with `loadkeys` in the initramfs, before any passphrase of
an encrypted volume is requested, and again while the system starts, and it writes the layout to
`/etc/vconsole.conf`. Its programs, `loadkeys` and the other tools of the console, appear below
`/usr/bin`, and `vlock`, which locks the console, authenticates through the service `vlock`.

Its `layout_catalog` states where the layout comes from: `kbd`, the keymaps of kbd itself, or
`xkb`, a layout of XKB, which `xkb_keymap` translates into a keymap of the console, so the console
types as the graphical sessions do. A keymap of XKB is loaded in the mode of Unicode, the initramfs
contains it, since the store is not mounted yet when it loads the layout, and
`/etc/vconsole.conf` names its path.
