# Fontconfig

The adapter `fontconfig` of the port `flavors.(flavor).display.fonts`. It provides the font
`packages` of the port and fontconfig as programs of its realization in the channel `root` of the
interface linux, so the fonts appear below
`/usr/share/fonts`, and it writes `/etc/fonts`: the entry point `fonts.conf`, which reads
`/usr/share/fonts`, the directory of the fonts of its packages and of every other program of the
generation, finds their cache at the `cache_directory` of the family `fontconfig_family`, `/usr/lib/fontconfig/cache`,
which its program `cache_program` builds into the programs of the root as one of the
`program_caches` it offers, so no start of the machine scans a font, retains any
further cache of the machine below `/var/cache/fontconfig` and the cache of an account below its
`.cache/fontconfig`, so `fc-cache` of an account writes its own, and every file of `conf.d`, the
rules of fontconfig itself, each a link to the rule in the package, since the package links its
rules relative to itself, and the preferred family for `sans-serif`, `serif`, `monospace` and
`emoji`, each of the `families` the port names, as a `preference` of the
family `fontconfig_family`. A family the port leaves out is the family of the font of the
appearance, bound through `core.concern` with the exception `appearance` of the port: the font of
text for `sans-serif`, the serif font for `serif`, or else the font of text, the monospaced font
for `monospace` and the font of symbols for `emoji`, and the package of every bound font joins the
`packages` once; a declined font or a font the flavor lacks leaves its family to fontconfig. The
`family` of the `replacement` is the family of the font of text where the port states none, and a
replacement without a family and without a font of text is an error at `replacement.family`. The
rules that assign the `family` of its `replacement` to every one of the `families` of its
`replacement` are `/etc/fonts/local.conf`, which the rule `51-local.conf` of fontconfig reads in
its location, ahead of the preferred families.

Every value of the `rendering` the port states replaces the rule of fontconfig for it in `conf.d`
with the rule of the package that states that value: the hinting replaces `10-hinting-slight.conf`,
the antialiasing `10-yes-antialias.conf`, the order of the subpixels `10-sub-pixel-none.conf`, the
filter `11-lcdfilter-default.conf` and the bitmaps `70-no-bitmaps-except-emoji.conf`, each with
its sibling below `share/fontconfig/conf.avail` of the package. A value the port leaves out retains
the rule of fontconfig.

The font directory of X11 of all its font packages, `x11_font_directory`, is a program of the
root as well, so it appears at `/usr/share/X11/fonts`.

Its texts in the format of fontconfig are in `foreign_code` beside this file: `fonts.conf`,
`52-default-fonts.conf`, `local.conf` and `replacement.conf`, the rule of one replaced family.

For the check of a machine, it offers in the channel `probes` the probe `font_cache`, which passes
where `/var/cache/fontconfig` contains no cache that a scan of fonts wrote at run time.
