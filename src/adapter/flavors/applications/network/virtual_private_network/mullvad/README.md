# Mullvad

The adapter `mullvad` of the role `flavors.(flavor).applications.network.virtual_private_network`:
the graphical program of Mullvad, the `package` of its settings, `mullvad-vpn` by default, among
the programs of its user, and the service `mullvad_gui` of the graphical session of that user,
which starts it in the tray of the panel. Before it starts the program, the service sets three
keys in `Mullvad VPN/gui_settings.json` below the directory of the configuration of the user:
`startMinimized`, so the window stays closed at the start, `monochromaticIcon`, so the icon in the
tray has one color, and `enableSystemNotifications` off, so the program sends no notifications.
The program writes that file itself whenever the person changes a setting, so the service keeps
every other key as it is.

The program reaches the daemon of Mullvad that the virtual private network of the machine,
`flavors.(flavor).network.virtual_private_network`, runs, through the socket of that daemon.
