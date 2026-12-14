# Locale

The port `flavors.(flavor).identity.locale`: the language of a flavor, its `language_tag`, such as
`de_DE.UTF-8`, and its `formats`, a locale for each format that differs from the language, by the
same names as the formats of `flavors.(flavor).region`: `time`, `numerals`, `currency`,
`measurement`, `paper`, `collation`, `address`, `telephone` and `names`. A format left out
follows the language. Its interface states the `language_tag`, every one of the `formats` with
its locale, the language tag where the settings state none, the `paper` of the locale of the
format `paper` by the name of its medium, such as `a4` or `letter`, for a program that prints. It
states no variable of a session: an adapter for Linux offers the variables a service of the init
needs to speak the language of the flavor in the channel `locale` of the interface `linux`.
