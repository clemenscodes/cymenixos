# Gimp

The adapter `gimp` of the port `flavors.(flavor).applications.images.editor`: GIMP,
started as `gimp` from the entry `gimp.desktop` of its package. It names no media type of its own,
so the viewer of images remains the program that opens an image.

Where the editors bind the theme of the flavor, GIMP follows its mode: every program of GIMP in
`bin`, `gimp` and the versioned `gimp-<version>` that its entry starts, receives
`--system-gimprc` with a file that states `(prefer-dark-theme yes)` for `dark_mode` and
`(prefer-dark-theme no)` for `light_mode`. It replaces the system file of GIMP, so a choice the
account makes in the preferences of GIMP still wins. The exception `appearance.theme` of the node
replaces the mode for the editors alone, and `appearance.theme = null`, or a flavor
without a theme, retains the package of GIMP unwrapped with its own theme.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `gimp.desktop`, in the channel `applications`, beside its
command.
