# Region

The port `flavors.(flavor).region`: the language, the formats, the clock and the time zone a
account reads, defined once for every program. It is a role of a user: its node in a flavor is the
region of every user, and an entry of `preferences.(user)` states what one user prefers, such as
`preferences.alice.region.language = "de_DE.UTF-8"`. It depends on the `locale` of the machine,
`flavors.(flavor).identity.locale`, and on its `time_zone`, `flavors.(flavor).identity.time_zone`,
both optional, so a region that states no language or no zone reads that of the machine.

- `language` is the language of the messages and of every format the port does not state, as the
  tag of a locale, such as `de_DE.UTF-8`. Left out, the region takes the language and every format
  of the locale of the machine, and a region without a language and without a locale of the
  machine is an error at its adapter.
- `formats` states a locale for each format that differs from the language: `time`, the dates
  and the times, `numerals`, `currency`, `measurement`, the units, `paper`, the size of a page,
  `collation`, the order in which text is sorted, `address`, the form of a postal address,
  `telephone`, the form of a telephone number, and `names`, the form of the name of an account,
  such as `de_DE.UTF-8` for the dates of an account that reads English messages. A format left out
  follows the language.
- `fallback_languages`, none by default, are the languages of the messages, in their order, of a
  program that has no messages in the language, such as `en_US`.
- `time_zone` is the time zone an account reads, by its name in the database of time zones, such as
  `Europe/Berlin`. Left out, a program reads the clock of the machine.
- `clock` states how a program shows the time and the date: its `hour_cycle`,
  `twelve_hour_cycle` or `twenty_four_hour_cycle`, and its `patterns` of the `date` and the
  `time`, as patterns of strftime, such as `%d.%m.%Y` and `%H:%M`. Every field is left out by
  default, so every program retains its own clock.

Its interface offers the language by its `locale`, such as `de_DE.UTF-8`, by its `tag` of BCP
47, such as `de-DE`, which browsers and other programs of the web read, and by its `code` of ISO
639, such as `de`, every format with its locale, the fallback languages, the time zone, that of
the machine where the settings state none, and the clock as the settings state it. A role that
reads the region states its exception through `cymenixos.region.structures.exception`.
