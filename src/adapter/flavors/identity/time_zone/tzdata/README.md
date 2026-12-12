# Tzdata

The adapter `tzdata` of the port `flavors.(flavor).identity.time_zone`. It provides the database of
time zones, the output `out` of tzdata alone, since its tools `tzselect`, `zdump` and `zic` are
those glibc already brings, as a program of the hierarchy,
so the zones appear below `/usr/share/zoneinfo`, and it
links `/etc/localtime` to the zone the `name` of the port names. Every session reads the directory
of the zones from `TZDIR`, `/usr/share/zoneinfo`, as programs such as those of ICU look for it.
Its interface offers the `name` of the zone.
