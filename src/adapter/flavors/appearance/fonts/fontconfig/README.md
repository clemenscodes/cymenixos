# Fontconfig

The adapter `fontconfig` of the port `flavors.(flavor).appearance.fonts`: the fonts of every use
for every program of its user that looks fonts up through fontconfig. It writes
`.config/fontconfig/conf.d/50-appearance.conf` in the home of its user, which the rules of
fontconfig read for every user, so `.config/fontconfig/fonts.conf` stays the account's own. The
file names the directory of the fonts of the package of every use the flavor states and the cache
of fontconfig for them, `cache` of the family `fontconfig_family` of `flavors/display/fonts`, built with the generation, so no
activation builds a cache of fonts, and prefers
the family of the font of text for `sans-serif`, and for `serif` where the flavor states no serif
font, the serif family for `serif`, the monospaced family for
`monospace` and the family of the symbols for `emoji`, so a program that requests a generic family
receives the family of its use before the families the machine prefers. The file is
`foreign_code/50-appearance.conf`, with every directory in the form of `foreign_code/directory.conf`
and every preference in the form of the `preference` of that family. Its user also receives
fontconfig itself, with `fc-list` and `fc-match`.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channel `home` of that interface, each a list of values in the
structure of its channel.
