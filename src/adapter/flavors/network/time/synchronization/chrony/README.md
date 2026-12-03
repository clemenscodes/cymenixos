# Chrony

The adapter `chrony` of the port `flavors.(flavor).network.time.synchronization`: `chronyd` as
the service `chrony`, running as the account `chrony`, which queries every server of the settings as a pool, so a name with several addresses yields several
sources,
steps the clock in the first three updates where it is more than a second off, and keeps the
clock of the hardware in line. Its configuration is `/etc/chrony.conf`, and its state, the drift
of the clock, lives below `/var/lib/chrony`, a directory every activation creates for the account.
