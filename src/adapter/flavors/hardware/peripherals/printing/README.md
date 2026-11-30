# Printing

The port `flavors.(flavor).hardware.peripherals.printing`: the print server of a flavor. Its
`addresses` are those the `server` listens on, `127.0.0.1:631` by default, and those of the
`clients` it admits, `127.0.0.1` by default. Its `browsing` is `activity`, where the server
announces its shared printers and finds those of others, as by default, or `inactivity`, and its
`default_sharing` is the scope of a new printer, the `machine` alone by default or the
`network`.
