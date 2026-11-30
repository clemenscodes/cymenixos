# Fontconfig

The adapter `fontconfig` of the port `flavors.(flavor).display.fonts`. It provides the font
packages of its `packages`, by default Iosevka, Victor Mono and Lilex of the Nerd Fonts, and
fontconfig as programs of the hierarchy, so the fonts appear below `/usr/share/fonts`, and it
writes `/etc/fonts`: the entry point `fonts.conf`, which reads the directory of the fonts and
every file of `conf.d`, the rules of fontconfig itself, and the preferred family for
`sans-serif`, `serif`, `monospace` and `emoji`, the `families` of the port. The rules that assign
the `family` of its `replacement` to every one of the `families` of its `replacement` are
`/etc/fonts/local.conf`, which the rule `51-local.conf` of fontconfig reads in its place, ahead of
the preferred families.

The font directory of X11 of all its font packages, `x11_font_directory`, is a program of the
hierarchy as well, so it appears at `/usr/share/X11/fonts`.
