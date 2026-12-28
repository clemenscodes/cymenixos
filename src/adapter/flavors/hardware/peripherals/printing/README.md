# Printing

The port `flavors.(flavor).hardware.peripherals.printing`: the print server of a flavor. Its
`addresses` are those the `server` listens on and those of the `clients` it admits, each none by
default, so the adapter retains the addresses its tool has by default. Its `browsing` is
true, where the server announces its shared printers and finds those of others, or
false, and none by default, so the adapter retains the browsing its tool has by default. Its
`default_sharing` is the scope of a new printer, the `machine` alone by default or the `network`.

The port reads nothing of its flavor. What an adapter reads, such as the locale of the machine for
the language of its messages and the size of its paper, belongs to that adapter.
