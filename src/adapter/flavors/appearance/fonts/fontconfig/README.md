# Fontconfig

The adapter `fontconfig` of the port `flavors.(flavor).appearance.fonts`: the fonts of every use
for every program of its user that looks fonts up through fontconfig. It writes
`.config/fontconfig/conf.d/50-appearance.conf` in the home of its user, which the rules of
fontconfig read for every user, so `.config/fontconfig/fonts.conf` stays the person's own. The
file names the directory of the fonts of the package of every use the flavor states, and prefers
the family of the font of text for `sans-serif` and `serif`, the monospaced family for
`monospace` and the family of the symbols for `emoji`, so a program that asks for a generic family
receives the family of its use before the families the machine prefers. The file is
`foreign_code/50-appearance.conf`, with every directory in the form of `foreign_code/directory.conf`
and every preference in the form of `foreign_code/preference.conf`. Its user also receives
fontconfig itself, with `fc-list` and `fc-match`.
