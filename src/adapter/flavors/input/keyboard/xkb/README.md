# XKB

The adapter `xkb` of the port `flavors.(flavor).input.keyboard`: the keyboard of its user as a
keymap of XKB, the description of keyboards every graphical session of Linux reads. The variables
`XKB_DEFAULT_LAYOUT`, `XKB_DEFAULT_VARIANT` and `XKB_DEFAULT_OPTIONS`, the options joined by
commas, name the layout, its variant and its options in every session of its user, and every
compositor that builds its keymap through libxkbcommon without a keymap of its own reads them.
Its interface offers the layout, the variant, the options and the repetition of the port to every
program that configures the keyboard itself, such as a compositor.
