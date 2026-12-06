# Udiskie

The adapter `udiskie` of the role `flavors.(flavor).applications.files.removable_storage`: udiskie
among the programs of its user and the service `udiskie` of the graphical session of that user,
which shows the removable storage in the tray of the panel and mounts it through the daemon of
udisks of the machine. Its settings become `program_options` of `.config/udiskie/config.yml`, which
udiskie reads as YAML and which is written as JSON, a subset of YAML: `automount`, on by default,
mounts every storage once it appears, `notification`, on by default, announces it, and `tray`,
`automatic` by default, shows the icon only while there is storage to show, or always where it is
`permanent`.
