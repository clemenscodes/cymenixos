# Udiskie

The adapter `udiskie` of the role `flavors.(flavor).applications.files.removable_storage`: udiskie
among the programs of its user and the service `udiskie` of the graphical session of that user,
which shows the removable storage in the tray of the panel and mounts it through the daemon of
udisks of the machine. Its settings become `program_options` of `.config/udiskie/config.yml`, which
udiskie reads as YAML and which is written as JSON, a subset of YAML: `automount`, on by default,
mounts every storage once it appears, `notification`, on by default, announces it where the account
has a service of notifications, the port `flavors.(flavor).session.desktop.notifications` or a panel
whose interface serves them, and never without one, and `tray`, `null` by default as in udiskie,
shows no icon, `automatic` shows it only while there is storage to show, and `permanent` always.

Where the account has a default terminal, `flavors.(flavor).applications.terminal`, the action "open
in terminal" of udiskie runs the program `udiskie-terminal`, which changes into the directory of the
mounted storage and starts the `command` of that terminal there, since udiskie appends the directory
as an argument that a terminal would run as a program. Its setting `terminal`, `true` by
default, or `false`, leaves udiskie without that action.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
