# Linux

The adapter `linux` of the port `flavors.(flavor).identity.host_name`: the host name of the kernel,
`/etc/hostname`, and the table of hosts that names the host name as an address of the machine
itself, which `/etc/hosts` of the root of its flavor joins with the other tables it receives. The
address `localhost` and the loopback interface `lo` belong to the root itself, so a flavor without a
host name still reaches `localhost`. It offers these files, that table and the invocation that sets
the host name in the phase `transition` as its realization in the channel `root` of the interface
`linux`.

It offers the probe `host_name` in the channel `probes`, which expects the running machine to have its name.
