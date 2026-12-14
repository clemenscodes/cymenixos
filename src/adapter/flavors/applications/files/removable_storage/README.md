# Removable storage

The port `flavors.(flavor).applications.files.removable_storage`: the program with which an account
mounts the removable storage of the machine, such as a stick of USB, in its graphical session, and
sees it in the tray of the panel. It needs the removable storage of the machine,
`flavors.(flavor).hardware.peripherals.removable_storage`, whose daemon mounts on its behalf, so a
flavor that states the program without it is an error that names both sides.

The program reads the notifications of the account, `flavors.(flavor).session.desktop.notifications`,
the panels, `flavors.(flavor).session.desktop.panel`, each of which states whether it serves the
notifications, and the terminals, `flavors.(flavor).applications.terminal`, of which it opens the
default one.
