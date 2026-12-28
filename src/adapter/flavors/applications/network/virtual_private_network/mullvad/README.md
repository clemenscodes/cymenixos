# Mullvad

The adapter `mullvad` of the role `flavors.(flavor).applications.network.virtual_private_network`:
the graphical program of Mullvad, the `package` of its settings, `mullvad-vpn` by default, among
the programs of its user, and the service `mullvad_gui` of the graphical session of that user,
which starts it in the tray of the panel. Before it starts the program, the service sets the keys of
`Mullvad VPN/gui_settings.json` below the directory of the configuration of the user that the node
and the adapter state: `startMinimized` from `startup.minimization`, so the window stays closed at
the start, `monochromaticIcon` from `icon.single_color` of the adapter, a boolean, `enableSystemNotifications` from `notifications`, and `preferredLocale` from the
`code` of the language of the region of the flavor, such as `de`, where the flavor has a region.
Where the node states no `notifications` and the flavor has no notification service, neither a
notifications adapter nor a panel that serves them, `enableSystemNotifications` is `false`, since
no service would show them. The exception `region` of the node replaces a value of the region for
the program alone, and `region = null` retains the language of the program. A setting
left out sets no key, and without any the service leaves the file as it is. The program writes that file itself
whenever the account changes a setting, so the service retains every other key as it is. The
directory `Mullvad VPN` persists, so the program finds its settings at every start of a machine
whose root is renewed.

The program reaches the daemon of Mullvad that the virtual private network of the machine,
`flavors.(flavor).network.virtual_private_network`, runs, through the socket of that daemon.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
