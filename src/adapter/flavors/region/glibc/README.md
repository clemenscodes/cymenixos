# Glibc

The adapter `glibc` of the port `flavors.(flavor).region`: the region of its user as the variables
of the locale that glibc reads in every session of that user. `LANG` and every category that
follows the language, `LC_ADDRESS`, `LC_COLLATE`, `LC_CTYPE`, `LC_IDENTIFICATION`, `LC_MESSAGES`,
`LC_NAME` and `LC_TELEPHONE`, name the language, and `LC_TIME`, `LC_NUMERIC`, `LC_MONETARY`,
`LC_MEASUREMENT` and `LC_PAPER` name the locale of their format, the language where the port
states none. Every category is set, so the locale of the machine reaches no category the region
decides. `TZ` names the file of the time zone in its `zone_database`, `tzdata` by default, where
the port states one, and `LOCALE_ARCHIVE` names the archive of its `locale_archive`,
`glibc-locales` by default, since the glibc of nixpkgs reads its own archive unless the variable
names another. Its interface offers the language by its locale and by its tag of BCP 47, the
locale without its encoding and its modifier and with a hyphen in place of the underscore, such as
`de-DE` for `de_DE.UTF-8`, every format with its locale and the time zone.

A `language` that is no locale of glibc, such as the tag `de-DE` instead of the locale
`de_DE.UTF-8`, is an error at the adapter, since glibc would ignore it and every program of the
session would run without a locale.
