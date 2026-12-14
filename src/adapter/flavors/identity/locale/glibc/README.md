# Glibc

The adapter `glibc` of the port `flavors.(flavor).identity.locale`. It provides the archive of
every locale of glibc as a program of the root, so the archive appears at
`/usr/lib/locale/locale-archive`, and it writes `/etc/locale.conf`: `LANG`, `LC_CTYPE`,
`LC_IDENTIFICATION` and `LC_MESSAGES` name the `language_tag` of the port, and `LC_TIME`,
`LC_NUMERIC`, `LC_MONETARY`, `LC_MEASUREMENT`, `LC_PAPER`, `LC_COLLATE`, `LC_ADDRESS`,
`LC_TELEPHONE` and `LC_NAME` name the locale of their format, the language tag where the port
states none. Every session receives the same variables and `LOCALE_ARCHIVE`, which names that
archive, since the glibc of nixpkgs looks for its archive in its own store path unless the
variable names another. It offers that program, that file and those variables as its realization in
the channel `root` of the interface `linux`, and the same variables in its channel `locale`, from
which a service, such as the display manager `sddm`, takes the language of the flavor.

Its interface states the `language_tag`, every format with its locale and the
`paper` of the locale of `LC_PAPER`: `letter` for a locale of a territory that prints on US
Letter as the Unicode CLDR lists them, such as `en_US.UTF-8` or `es_MX.UTF-8`, and `a4` for every
other locale, such as `de_DE.UTF-8` or `C.UTF-8`.
