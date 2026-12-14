# The family of fontconfig

The family `fontconfig_family`: what every adapter of fontconfig shares, `fontconfig` of the port
`flavors.(flavor).display.fonts` for the machine and `fontconfig` of the port
`flavors.(flavor).appearance.fonts` for an account, so no adapter knows the other and the platform
knows no fontconfig. Every adapter reads it from
`cymenixos.tree.families."flavors/display/fonts/fontconfig_family"`.

- `preference` is the rule of fontconfig in `foreign_code/preference.conf` that prefers a family
  of fonts for a generic family, such as `Iosevka Nerd Font` for `monospace`.
- `cache` is a function of a list of font packages that yields the cache of fontconfig of `cache`
  for them, which the fontconfig of an account names for the fonts of its uses, since its packages
  are paths of the store and no programs of the hierarchy below `/usr/share/fonts`.
- `cache_directory` is `/usr/lib/fontconfig/cache`, the cache of fontconfig for `/usr/share/fonts`
  that the root of a flavor builds with the generation and the fontconfig of the machine reads.
