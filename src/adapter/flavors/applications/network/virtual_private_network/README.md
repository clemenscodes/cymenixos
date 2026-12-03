# Virtual private network

The port `flavors.(flavor).applications.network.virtual_private_network`: the program with which
a person sees and controls the virtual private network of the machine in its graphical session,
such as the window and the icon in the tray of Mullvad.

It depends on the virtual private network of the machine,
`flavors.(flavor).network.virtual_private_network`, whose daemon the program controls, so a flavor
that states the program without the network is an error that names both sides.
