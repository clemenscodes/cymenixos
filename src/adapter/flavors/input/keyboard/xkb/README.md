# XKB

The adapter `xkb` of the port `flavors.(flavor).input.keyboard`: the keyboard of its user as a
keymap of XKB, the description of keyboards every graphical session of Linux reads. The variables
`XKB_DEFAULT_LAYOUT`, `XKB_DEFAULT_VARIANT` and `XKB_DEFAULT_OPTIONS`, the options joined by
commas, name the layout, its variant and its options in every session of its user, and
`XKB_DEFAULT_MODEL` names its model where the port states one, so every compositor that builds its
keymap through libxkbcommon without a keymap of its own reads them. It offers these variables as
its realization in the channel `home` of the interface linux. Its interface offers the
model, the layout, the variant, the options, the repetition and the bindings of the port to every
program that configures the keyboard itself, such as a compositor, and the `directory` of its
`registry`, `share/X11/xkb` in its `package`, `xkeyboard_config` of the platform by default.
