# Papirus

The adapter `papirus` of the port `flavors.(flavor).appearance.icons`: the theme of icons Papirus,
whose `name` and whose `package` its interface offers. It reads the theme of its user through
`core.concern`, with the exception `appearance.theme` of its node laid over it: the mode of the
theme picks `Papirus-Dark` or `Papirus-Light`, and the folders take the color of Papirus nearest to
the `accent` of the palette of the theme, the color whose red, green and blue come closest to those
of the accent, through `core.appearance.nearest_color`. Without a theme, or where the exception
is `null`, it is `Papirus-Dark` with the folders its package ships. Its setting `name`, none by default, names a
theme of the package in place of the one the mode picks. Its setting `package` is the package of
the themes, `papirus-icon-theme` by default, and its setting `folders.color` names a color of the
folders of Papirus, such as `blue`, `violet` or `nordic`, none by default, so the theme decides it,
with which the adapter builds the package.

The theme is a link below `.icons` and `.local/share/icons` of the home of its user, where the
specification of icon themes looks for it, and the package and the icons of hicolor, which every
theme of Papirus inherits, are programs of its user, so a program finds the themes `Papirus`,
`Papirus-Dark` and `Papirus-Light` below the `share/icons` of the profile of its user as well.

Its program `cache_program` writes the cache of every theme of icons of the programs of the
root, which it offers as one of the `program_caches` in the channel `root`, so a theme that
several programs of the machine fill, such as hicolor, is read through one cache.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `home` and `root` of that interface, each a list of values in
the structure of its channel.
