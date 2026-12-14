# Network manager applet

The adapter `network_manager_applet` of the role `flavors.(flavor).applications.network.connections`:
the applet of NetworkManager, the `package` of its settings, `networkmanagerapplet` by default,
among the programs of its user, and `nm-applet` as a service of the graphical session of that
user, which lets the account join the networks and enter their passphrases. Where a panel of the
session states in its interface that it hosts the tray, the applet runs as `nm-applet
--indicator`, which shows the networks in that tray through the protocol of the indicators, the
only tray a session of Wayland has; without such a panel it runs without the flag.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
