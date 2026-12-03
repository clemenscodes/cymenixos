# Qt

The adapter `qt` of the port `flavors.(flavor).appearance.toolkits.(toolkit)`: the look of every
program of Qt 5 and 6 of its user through Kvantum, in the theme Kvantum brings itself, since the
format of a theme of Kvantum takes more than the colors of a palette. The platform theme is that of
qt5ct for Qt 5 and of qt6ct for Qt 6, which both answer to the name `qt5ct`, and the files
`qt5ct.conf` below `.config/qt5ct` and `qt6ct.conf` below `.config/qt6ct` select the style of
Kvantum and, where the user has icons, name the theme of icons of the appearance, with the
exception of the appearance of its node laid over it through `core.concern`.

The variables of the session select qt5ct as the platform theme and Kvantum as the style, leave
the decoration of windows to the compositor and scale by the screen, and where the user has a
desktop, `QT_QPA_PLATFORM` prefers the protocol of its display: Wayland with X11 as its fallback,
or X11 alone. The user gains the plugins of Kvantum for both versions, qt5ct, qt6ct and the plugins
of Wayland for both versions, which Qt finds beside the programs of the profile of its user.
