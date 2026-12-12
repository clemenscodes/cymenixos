# Fonts

The port `flavors.(flavor).display.fonts`: the fonts of a flavor and how they are drawn. Every
setting states nothing by default, so fontconfig keeps its own choices.

- `packages` are the fonts the flavor installs, none by default.
- `families` name the family a program receives for the generic families `monospace`,
  `sans_serif` and `serif`, and for `emoji`, each none by default, so the adapter takes the fonts
  of the appearance.
- `replacement`, none by default, names a `family`, none by default, so the adapter takes the font
  of text of the appearance, and its `families`, every one of which a program receives as that
  family in its place.

The fonts read the fonts of the appearance of the flavor, its font of text,
`flavors.(flavor).appearance.fonts.text`, its monospaced font,
`flavors.(flavor).appearance.fonts.monospace`, its font of symbols,
`flavors.(flavor).appearance.fonts.symbols`, and its serif font,
`flavors.(flavor).appearance.fonts.serif`, each where the flavor has one, and the setting
`appearance` is the exception of the appearance of `core.appearance` for the fonts of the machine,
which an adapter lays over each through `core.concern`. Each of these roles belongs to an account,
so the fonts read them for every user and an adapter takes the font every user shares through
`core.appearance.shared_interface`, and none where the users differ.
- `rendering` states how a glyph is drawn: its `hinting`, `no_hinting`, `slight_hinting`,
  `medium_hinting` or `full_hinting`, its `antialiasing`, `presence` or `absence`, its `subpixel`
  rendering by the `order` of the subpixels of the screen, `no_order`, `rgb_order`, `bgr_order`,
  `vertical_rgb_order` or `vertical_bgr_order`, and by the `filter` against colored fringes,
  `no_filter`, `default_filter`, `light_filter` or `legacy_filter`, and the `bitmaps` a program
  receives, `every_bitmap`, `emoji_bitmaps`, where bitmaps serve emoji alone, or `outline_fonts`,
  where no font of bitmaps serves at all.
