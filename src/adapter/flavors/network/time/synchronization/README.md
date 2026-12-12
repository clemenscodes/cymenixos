# Synchronization

The port `flavors.(flavor).network.time.synchronization`, an `Option`: which `servers` set the
clock of the flavor, the public pool of NTP `pool.ntp.org` unless it states others. A server
states its `name`, its `kind`, `pool` by default, a name with several addresses that each become
a source, or `server`, a single source, its `burst`, `initial` by default, which sends a burst of
requests at the start so the clock is set within seconds, or `absence`, and its `authentication`,
`absence` by default, or `network_time_security`, NTS, which authenticates the server.

Its setting `step` states the `threshold`, a second by default, beyond which the clock jumps
instead of slewing, and the `limit` of updates in which it may, three by default, or none, so the
clock only slews. Its setting `hardware_clock.synchronization` is true by default and keeps the
clock of the hardware in line with the clock of the system. Its setting `clients.networks` names
the networks, such as `192.168.178.0/24`, whose machines may set their clocks by this flavor, none
by default, so the flavor serves no clock.
