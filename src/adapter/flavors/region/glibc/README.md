# Glibc

The adapter `glibc` of the port `flavors.(flavor).region`: the region of its user as the variables
of the locale that glibc reads in every session of that user. `LANG` and every category that
follows the language alone, `LC_CTYPE`, `LC_IDENTIFICATION` and `LC_MESSAGES`, name the language,
and `LC_TIME`, `LC_NUMERIC`, `LC_MONETARY`, `LC_MEASUREMENT`, `LC_PAPER`, `LC_COLLATE`,
`LC_ADDRESS`, `LC_TELEPHONE` and `LC_NAME` name the locale of their format, the language where the
port states none. Where the port states no language, the language and every format the port
leaves out are those of the locale of the machine. Every category is set, so the locale of the
machine reaches no category the region decides. Where the port states `fallback_languages`,
`LANGUAGE` names the language without its encoding first and then every fallback language, joined
by colons, such as `de_DE:en_US`, the order in which gettext looks for the messages of a program.
`TZ` names the file of the time zone of the region in its `zone_database`, `tzdata` by default,
the zone the port states or else the zone of the machine, and `LOCALE_ARCHIVE` names the archive of its `locale_archive`, `glibc-locales`
by default, since the glibc of nixpkgs reads its own archive unless the variable names another.

Its interface offers the language by its locale, by its tag of BCP 47, the locale without its
encoding and its modifier and with a hyphen in place of the underscore, such as `de-DE` for
`de_DE.UTF-8`, and by its code, the part of that tag before the territory, such as `de`, every
format with its locale, the fallback languages, the time zone, that of the machine where the port
states none, and the clock of the port.

A `language` that is no locale of glibc, such as the tag `de-DE` instead of the locale
`de_DE.UTF-8`, is an error at the adapter, since glibc would ignore it and every program of the
session would run without a locale, and so is a region that states no language on a machine
without a locale.
