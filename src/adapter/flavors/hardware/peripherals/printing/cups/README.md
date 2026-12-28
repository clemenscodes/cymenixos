# CUPS

The adapter `cups` of the port `flavors.(flavor).hardware.peripherals.printing`. It runs the print
server `cupsd` as the service `cups` and writes `/etc/cups`: `cupsd.conf` from the settings of
the port, the `addresses` its server listens on and those of its clients, its `browsing` and its
`default_sharing`, where the port states no addresses, `127.0.0.1:631` for the server and
`127.0.0.1` for its clients, and where it states no browsing, true, as CUPS has it, with the policy `default` of `foreign_code/policy.conf`, which lets the owner
of a job or the system group change or cancel it and lets the system group alone administer the
printers, `cups-files.conf` of `foreign_code/cups-files.conf`, `client.conf`, `snmp.conf` and
every file below `etc/cups` of the `drivers` of its settings, HPLIP by default. The programs of
the server, the backends `smb` of Samba and `https`, the filters, Ghostscript and the drivers form
one environment, which the server reads through `ServerBin` and `DataDir`, whose `share/cups` every
session finds through `CUPS_DATADIR`, and whose filters and programs are the `PATH` of every filter.

The adapter depends on the locale of the machine, `flavors.(flavor).identity.locale`, where the
flavor states one, and `cupsd.conf` reads it: `DefaultLanguage` is its language tag without its
codeset, such as `de_DE`, and `DefaultPaperSize` is its paper, such as `a4`. Its setting `locale`
is the exception of the print server, the structure `locale_exception` of the core `region`: its
`language_tag` and its `paper` replace those of the locale. Without a locale, or with
`locale = null` in its settings, both lines stay out, so `cupsd` retains its own
defaults.
The desktop entry of CUPS opens its web interface with `xdg-open`, which the role of the
associations, `flavors.(flavor).applications.associations`, gives every account that states it, so
the adapter installs no opener of its own: the entry runs in the session of an account, and no
service of the system opens a link.

The system group is `root` alone, so no group administers the server beside the grants, and the
server runs its filters and backends as the service account `cups` in the group `lp`, which the
rules of the devices give the printers. Its authentication is the service `cups`, and the mechanism
of `cups-pk-helper`, a service of the init and a provider of the bus and of the authorization,
which starts once the system bus runs and the socket `/run/cups/cups.sock` of the server exists,
since the mechanism connects to both at its start, and ends with an error where the socket is still
absent after ten seconds, so the init starts it again later, administers the printers through polkit for whom the authorization admits. The server writes its
access, error and page logs to its standard error, which the log of its service retains. The device
manager receives the rules of the drivers, and the kernel never loads `usblp` by itself, since the
server reaches a printer on USB through libusb.

The server registers every printer and its profiles of color with the color manager on the system
bus, `org.freedesktop.ColorManager`, and the bus of CymenixOS starts no service on demand, so the
adapter runs `colord` as a service of the init, as the service account `colord` through `setpriv`,
with its state below `/var/lib/colord`, which an invocation of the phase `transition` creates for
that account at every start and switch, and hands its policies to the bus and to the
authorization. The color manager is ready once it owns
its name on the bus, a readiness of the variant `bus_name` that the init checks with the probe the
message bus hands it, so no program of the adapter asks the bus itself. The server starts once the
system bus runs, beside the color manager and never after it, since the server needs no color
manager to print, and registers with the color manager what it reaches. The wait of the helper for
the socket of the server is the first invocation of the program `cups-pk-helper-start`, with a
bounded retry, never a loop of a shell.

The state of the server, its printers and its certificates, lives below `/var/lib/cups`, which
`cups-files.conf` names as its `ServerRoot`. At every activation, the program of `server_root.sh`
replaces the links there by a link to every file of `/etc/cups`, beside the files the server writes,
so the server reads the types and conversions of its drivers there. Once the flavor has a discovery
of names, `flavors.(flavor).network.names.discovery`, the service `cups-browsed` adds the printers
it announces, with its empty `/etc/cups/cups-browsed.conf`, with the programs of CUPS and the basic
programs, such as `echo`, which `ippfind` runs for every printer it finds, on its path. Where the `opening` of its `firewall` is true
instead of false, its default, the adapter opens TCP port 631 of the server in the firewall.

Its realization in the channel `authentication` needs no reader: without a stack cups still prints,
and only its administration, which asks for a password, refuses every request.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `firewall`, `services`, `bus`, `devices`, `authentication`,
`authorization`, `drivers` and `root` of that interface, each a list of values in the structure of
its channel.

It offers the probe `cups` in the channel `probes`, which expects cupsd to run.
