# Fontconfig

The adapter `fontconfig` of the port `flavors.(flavor).display.fonts`. It provides the font
`packages` of the port and fontconfig as programs of the hierarchy, so the fonts appear below `/usr/share/fonts`, and it
writes `/etc/fonts`: the entry point `fonts.conf`, which reads `/usr/share/fonts`, the directory
of the fonts of its packages and of every other program of the generation, finds their cache at
`cymenixos.linux.paths.font_cache`, `/usr/lib/fontconfig/cache`, which the hierarchy builds with the
generation, so no start of the machine scans a font, keeps any further cache of the machine below
`/var/cache/fontconfig` and the cache of an account below its `.cache/fontconfig`, so `fc-cache`
of an account writes its own, and
every file of `conf.d`, the rules of fontconfig itself, each a link to the rule in the package,
since the package links its rules relative to itself, and the preferred family for
`sans-serif`, `serif`, `monospace` and `emoji`, the `families` of the port, each a preference of
`cymenixos.linux.font_configuration`. The rules that assign
the `family` of its `replacement` to every one of the `families` of its `replacement` are
`/etc/fonts/local.conf`, which the rule `51-local.conf` of fontconfig reads in its place, ahead of
the preferred families.

The font directory of X11 of all its font packages, `x11_font_directory`, is a program of the
hierarchy as well, so it appears at `/usr/share/X11/fonts`.

Its texts in the format of fontconfig are in `foreign_code` beside this file: `fonts.conf`,
`52-default-fonts.conf`, `local.conf` and `replacement.conf`, the rule of one replaced family.
