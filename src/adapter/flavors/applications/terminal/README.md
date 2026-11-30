# Terminal

The port `flavors.(flavor).applications.terminal`: the emulator of the terminal of a user, a role.
Its node in a flavor is the terminal of every user of that flavor, and the entry of a user at
`preferences.<user>.applications.terminal` states the terminal that user prefers. Its interface is
an `application`: the command that starts it, its desktop entry and the media types it opens. It
reads the theme and the monospace font of the appearance of its user,
`flavors.(flavor).appearance.theme` and `flavors.(flavor).appearance.fonts.monospace`, each where
the flavor has one. Its setting `appearance` is the exception of the appearance for the terminal alone, such as
`appearance.fonts.monospace.size = 14`, which its adapter lays over the concern it reads.
