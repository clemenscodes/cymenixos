# Chrony

The adapter `chrony` of the port `flavors.(flavor).network.time.synchronization`: `chronyd` as the
service `chrony`, running as the account `chrony`. Every server of the settings becomes a line
`pool` or `server` of its kind, with `iburst` where its `burst` is `true` and `nts` where its
`authentication` is `network_time_security`. The `clock_correction` of the port becomes `makestep` with its
threshold in seconds and its limit, and `hardware_clock.synchronization` becomes `rtcsync`. Every
network of `clients.networks` becomes a line `allow`, and the adapter opens UDP port 123 of the
firewall to those networks alone. Its configuration is `/etc/chrony.conf`, and its state, the drift
of the clock and the cookies of NTS, lives below `/var/lib/chrony`, a directory every activation
creates for the account and the adapter offers in the channel `persistence`.

With a `clock_correction` it also records the time every minute, in the service `clock_record`, and
restores a clock that is behind that record as the last step of a start, before any service, as
`clock_record` describes. So certificates and tunnels, which refuse a clock that is behind, work
before the first answer of a server arrives. The record persists below `/var/lib/clock`.
The kernel sets the clock from the clock of the hardware once the driver `rtc_cmos` loads, which would
undo the restoration, so the adapter loads that driver earlier, in the phase `start`.

It offers its service in the channel `services`, its program, account,
configuration and the invocation of the phase `transition` that creates its state in the channel `root`, and the opening of the firewall in
the channel `firewall` of the interface `linux`.
