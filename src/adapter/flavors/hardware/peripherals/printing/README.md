# Printing

The port `flavors.(flavor).hardware.peripherals.printing`: the print server of a flavor. Its
`addresses` are those the `server` listens on, `127.0.0.1:631` by default, and those of the
`clients` it admits, `127.0.0.1` by default. Its `browsing` is `activity`, where the server
announces its shared printers and finds those of others, as by default, or `inactivity`, and its
`default_sharing` is the scope of a new printer, the `machine` alone by default or the
`network`.

The print server reads the locale of the machine, `flavors.(flavor).identity.locale`, where the
flavor states one, for the language of its messages and of its web interface and for the size of
the paper a new printer takes. Its setting `locale` is the exception of the print server, the
structure `locale_exception` of the core `region`: its `language_tag` and its `paper` replace those
of the locale, and `locale.presence = "absence"` declines the locale, so the print
server keeps the defaults of its adapter.
