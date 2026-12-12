# Connections

The port `flavors.(flavor).applications.network.connections`: the program with which a person sees
the networks of the machine and joins, leaves and configures them in its graphical session, as far
as the grants of `network_connections` of the account reach.

The port depends on the region of the person, `flavors.(flavor).region`, and on the
notifications of its session, `flavors.(flavor).session.desktop.notifications`, each where the
flavor has it, and on every panel of the session, `flavors.(flavor).session.desktop.panel`, whose
interface states whether it offers a tray for the icon of the program. The setting `region` is the
exception of the region for the program, none by default, and `region.presence = "absence"`
declines the region, so the program keeps its own language. Its setting `notifications`, `presence`
or `absence`, states whether the program announces a change of a connection on the desktop, and a
program left without it keeps its own behaviour.
