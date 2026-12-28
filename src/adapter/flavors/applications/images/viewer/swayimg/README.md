# Swayimg

The adapter `swayimg` of the port `flavors.(flavor).applications.images.viewer`: swayimg,
started as `swayimg` from `swayimg.desktop`, the viewer of JPEG, PNG, GIF, WebP, BMP, TIFF, AVIF,
HEIF, HEIC, SVG, PPM, PBM and TGA images. `foreign_code/swayimg.desktop` becomes its own entry in
`.local/share/applications` of the home, which names these types instead of the entry of the
package.

Its file `.config/swayimg/init.lua` starts with the colours of the theme of the flavor, where the
viewers bind one: `foreign_code/colors.lua` gives the window of the viewer and of the gallery the
background, the selected thumbnail the selection, every other thumbnail the surface, the border
of the selected thumbnail the accent, the mark the border and the text the foreground of the
palette, each turned from `#rrggbb` or `#rrggbbaa` into the `0xaarrggbb` of swayimg. The font of
text of the flavor follows, its family and its size turned from points into the pixels of
swayimg at 96 dots per inch. The exception `appearance` of the node replaces a value for the
viewers alone, and `appearance.theme.presence` or `appearance.fonts.text.presence` set to
`absence` retains the colours or the font of swayimg.

The file then loads the other images of the directory of the opened file, so they can be browsed,
where `listing.adjacent_files` of its settings is `true`, and it adds
`foreign_code/vim_keys.lua`, which moves through the images and through the gallery with the keys
of vi, `g` to the first and `G` to the last, and quits on `q`, where the style of the key bindings
of the keyboard of the flavor, bound with the exception the node states in `input.keyboard`, is
`vim_style`. A setting left out adds nothing, so swayimg retains its own default.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `swayimg.desktop`, in the channel `applications`, beside its
command.
