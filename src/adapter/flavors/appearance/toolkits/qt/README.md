# Qt

The adapter `qt` of the port `flavors.(flavor).appearance.toolkits.(toolkit)`: the look of every
program of Qt 5 and 6 of its user through qt5ct. The platform theme is that of qt5ct for Qt 5 and
of qt6ct for Qt 6, which both respond to the name `qt5ct`, and the files `qt5ct.conf` below
`.config/qt5ct` and `qt6ct.conf` below `.config/qt6ct` name its `style`, where it states one, and,
where the user has icons, the theme of icons of the appearance, where the user has a theme, the
palette of the theme as the color scheme of qt5ct and qt6ct, `foreign_code/colors.conf` filled with
the palette, through `custom_palette` and `color_scheme_path`, and, in the section `[Fonts]`, where
the user has a font of text, that font as `general`, and where the user has a monospaced font,
that font as `fixed`, with the exception of the appearance of its node laid over each through
`core.concern`, so an exception overrides a color or a size, or declines the theme or a font and
retains the palette or the font of Qt itself.

Its setting `style`, none by default, is the style of every program of Qt, such as `kvantum`,
Kvantum in the theme it brings itself, since the format of a theme of Kvantum takes more than the
colors of a palette; `QT_STYLE_OVERRIDE` names it as well. Without a style, Qt draws its own. Its
setting `window_decoration`, none by default, is false where the compositor decorates the
windows and no program of Qt draws a decoration of its own, through
`QT_WAYLAND_DISABLE_WINDOWDECORATION`, or true, where every program retains the decoration Qt
draws, as it does without the setting.

The variables of the session select qt5ct as the platform theme and scale by the screen, and where
the user has a desktop, `QT_QPA_PLATFORM` prefers the protocol of its display: Wayland with X11 as
its fallback, or X11 alone. The user gains the plugins of Kvantum for both versions, qt5ct, qt6ct
and the plugins of Wayland for both versions, which Qt finds beside the programs of the profile of
its user.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channel `home` of that interface, each a list of values in the
structure of its channel.
