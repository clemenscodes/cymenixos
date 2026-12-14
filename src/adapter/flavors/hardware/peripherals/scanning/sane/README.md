# SANE

The adapter `sane` of the port `flavors.(flavor).hardware.peripherals.scanning`: the scanners the
backends of SANE reach, `sane-backends` and every backend of its `backends`, such as the one of
HPLIP. Their configuration joins into `/etc/sane.d`, real files root can edit, and their libraries
into one directory, `/usr/lib/sane`. Every session reads the configuration through
`SANE_CONFIG_DIR` and finds the backends through `LD_LIBRARY_PATH`, as SANE looks for both. The
device manager receives the rules of every backend, which give the scanners to the groups
`scanner` and `lp`, and the rule of `foreign_code/99-sane.rules`, which lets the group `scanner`
read and write every device a backend matches through an ACL. The file `net.conf` of the backend
`net` names no host, and the programs of `sane-backends`, such as `scanimage`, appear below
`/usr/bin`. Every activation creates `/var/lock/sane`, owned by the group `scanner` with mode
`0770`, where the backends lock their devices.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `devices` and `root` of that interface, each a list of values
in the structure of its channel.
