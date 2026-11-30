# Region

The port `flavors.(flavor).region`: the language, the formats and the time zone a person reads,
defined once for every program. It is a role of a user: its node in a flavor is the region of
every user, and an entry of `preferences.(user)` states what one user prefers, such as
`preferences.alice.region.language = "de_DE.UTF-8"`.

- `language` is the language of the messages, of the order in which text is sorted and of every
  format the port does not state, as the tag of a locale, such as `de_DE.UTF-8`.
- `formats` states a locale for each format that differs from the language: `time`, the dates
  and the times, `numerals`, `currency`, `measurement`, the units, and `paper`, the size of a page,
  such as `de_DE.UTF-8` for the dates of a person who reads English messages. A format left out
  follows the language.
- `time_zone` is the time zone a person reads, by its name in the database of time zones, such as
  `Europe/Berlin`. Left out, a program reads the clock of the machine.

Its interface offers the language by its `locale`, such as `de_DE.UTF-8`, and by its `tag` of BCP
47, such as `de-DE`, which browsers and other programs of the web read, every format with its
locale, the language where the settings state none, and the time zone.
