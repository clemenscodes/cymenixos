# Console

The port `flavors.(flavor).identity.console`: the console of a flavor and the keyboard it types
with. It depends on the keyboard of the flavor, `flavors.(flavor).input.keyboard`, a role of every
user, which it reads for every user, so the console types with the same `model`, `layout`, `variant`
and `options` as every graphical session, such as the layout `de`, without stating them again: the
keyboard every user shares, through `core.appearance.shared_interface`, and no keyboard of the
flavor where the users differ, since the console serves them all.

Its `keyboard` is the exception of the console from that keyboard, the structure `keyboard` of
`cymenixos.input.structures.exception`: every field it states replaces that of the keyboard of the
flavor, such as the option `terminate:ctrl_alt_bksp` in place of the options of the sessions, and
every field it leaves out follows that keyboard. Where the flavor states no keyboard, the console
types with what its `keyboard` states alone, and its `presence`, `absence`, declines the keyboard
of the flavor, so the console keeps the keymap of the kernel. The `repetition` of a keyboard does
not reach the console.
