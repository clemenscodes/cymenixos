# Kbd

The adapter `kbd` of the port `flavors.(flavor).identity.console`. It loads the `layout` of the
keyboard of the console, that of the keyboard of the flavor with the exception of the port laid
over it, into the console with `loadkeys` in the initramfs, before any passphrase of an encrypted
volume is requested, and again while the system starts, and it writes the layout to
`/etc/vconsole.conf`. Where the console knows no layout, because the flavor states no keyboard and
the port no layout, or because the port declines the keyboard, it loads no keymap and writes no
file, so the console retains the keymap of the kernel. Its programs, `loadkeys` and the other tools
of the console, appear below `/usr/bin`, and `vlock`, which locks the console, authenticates
through the service `vlock`. It offers the invocation of the start in the phase `start` of the
channel `services`, the invocation of the initramfs in its phase `console`, which runs once the
devices exist, and the contents of the initramfs in the channel `early`, the service `vlock` in the channel
`authentication`, and its programs and files in the channel `root` of the interface `linux`.

Its `layout_catalog` states where the layout comes from: `kbd`, the keymaps of kbd itself, or
`xkb`, a layout of XKB, which `xkb_keymap` translates into a keymap of the console, so the console
types as the graphical sessions do. A keymap of XKB is loaded in the mode of Unicode, the initramfs
contains it, since the store is not mounted yet when it loads the layout, and
`/etc/vconsole.conf` names its path.

The `model`, the `variant` and the `options` describe a layout of XKB alone, so `xkb_keymap`
passes them to its translation. With the catalog `kbd`, a keymap of kbd has none of them: those of
the keyboard of the flavor do not reach it, and any of them that the port itself states is an
error at `keyboard`.
