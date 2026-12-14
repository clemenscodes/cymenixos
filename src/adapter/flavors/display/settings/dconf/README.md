# Dconf

The adapter `dconf` of the port `flavors.(flavor).display.settings`: dconf, the store of the
settings of GNOME and GTK, as a program it offers in the channel `root` of the interface linux,
whose service the session bus starts on demand. The profile `/etc/dconf/profile/user` reads the
settings of the account first and then a database of the default values of the settings,
`default_values`, keyed by the path of a setting and then by its key, each value in the text of a
GVariant, such as `'prefer-dark'`. The subdirectory `database` compiles that database.
`GIO_EXTRA_MODULES` names the module of dconf for GIO, so every program of GTK reads and writes its
settings through dconf.
