# Linux

The adapter `linux` of the port `flavors.(flavor).identity.host_name`: the host name of the kernel,
`/etc/hostname`, and the table of hosts that names `localhost` and the host name as addresses of
the machine itself, which `/etc/hosts` of the hierarchy joins with the other tables it receives.
Since those addresses reach the machine through its loopback interface `lo`, which the kernel
creates down, the transition raises it beside the host name, so a program of the machine reaches
another at `localhost` even where the flavor has no network connection.
