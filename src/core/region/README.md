# Region

The concepts of the region of an account that every port reading the region shares. `hour_cycles`
is the type of the cycle of the hours of a clock, `twelve_hour_cycle` or
`twenty_four_hour_cycle`. `time_pattern` turns a clock into the pattern of strftime of its time:
the pattern of the time its `patterns` state, or else `%I:%M %p` for the `twelve_hour_cycle` and
`%H:%M` for the `twenty_four_hour_cycle`, or `null` where the clock states neither, so a program
retains the time of its locale.

Its `structures` are the shapes the ports of the region and of the locale share:

- `formats` names a locale for every format, `time`, `numerals`, `currency`, `measurement`,
  `paper`, `collation`, `address`, `telephone` and `names`, the form an interface offers.
- `format_settings` names the same formats, each optional and left out by default, the form a
  setting states, where a format left out follows the language.
- `clock` states how a program shows the time and the date: its `hour_cycle` and its `patterns`,
  the `date` and the `time` as patterns of strftime, such as `%d.%m.%Y` and `%H:%M`, every field
  optional and left out by default, so a program retains its own clock.
- `exception` is the exception of the region that a role states where its program differs from
  every other program of its user, such as a program that shows English while the account reads
  German: every field of the interface of the port `flavors.(flavor).region` is optional in it and
  left out by default, the `language` by its `locale`, its `tag` and its `code`, every one of the
  `formats`, the `fallback_languages`, the `time_zone` and the `clock`. A role port that reads the
  region states it as its setting `region`, an option of this exception, empty by default, whose
  `null` declines the region for the role, so its program retains its own language and formats, and its adapter binds it
  with the interface it reads through `concern`.
- `locale_exception` is the exception of the locale of the machine,
  `flavors.(flavor).identity.locale`, that a port of the machine states where its program differs
  from the locale, such as a printer that retains the paper of its maker: its `language_tag`, every
  one of its `formats` and its `paper`, each optional and left out by default. A port states it as
  an option, and its `null` declines the locale for the port.
- `time_zone_exception` is the exception of the time zone of the machine,
  `flavors.(flavor).identity.time_zone`, in the same form: its `name`, optional and left out by
  default, stated as an option whose `null` declines the time zone for the port.
