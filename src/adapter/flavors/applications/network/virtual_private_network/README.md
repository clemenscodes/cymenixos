# Virtual private network

The port `flavors.(flavor).applications.network.virtual_private_network`: the program with which
a person sees and controls the virtual private network of the machine in its graphical session,
such as the window and the icon in the tray of Mullvad.

It depends on the virtual private network of the machine,
`flavors.(flavor).network.virtual_private_network`, whose daemon the program controls, so a flavor
that states the program without the network is an error that names both sides.

Its setting `startup.minimization`, `presence` or `absence`, states whether the program starts
with its window closed, and `notifications` whether it sends notifications; a setting left out
stays with the program.

The port depends on the region of the person, `flavors.(flavor).region`, and on the
notifications of its session, `flavors.(flavor).session.desktop.notifications`, each where the
flavor has it, and on every panel of the session, `flavors.(flavor).session.desktop.panel`, whose
interface states whether it offers a tray for the icon of the program. The setting `region` is the
exception of the region for the program, none by default, and `region.presence = "absence"`
declines the region, so the program keeps its own language.
