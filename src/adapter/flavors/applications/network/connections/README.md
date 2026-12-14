# Connections

The port `flavors.(flavor).applications.network.connections`: the program with which an account sees
the networks of the machine and joins, leaves and configures them in its graphical session, as far
as the grants of `network_connections` of the account reach.

The port depends on every panel of the session, `flavors.(flavor).session.desktop.panel`, whose
interface states whether it offers a tray for the icon of the program, and states no setting.
