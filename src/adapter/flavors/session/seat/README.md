# Seat

The port `flavors.(flavor).session.seat`: the manager of the seats of a flavor, which opens the
devices of the graphics and of the input for the session that is active at a seat and takes them
back when another session becomes active, so a graphical session, such as Hyprland, reaches them
without a right of its own on the devices. A change of its adapter needs a reboot, since the
sessions that run reach their devices through it.

It depends on the login of its flavor. A login whose interface states that it manages the seats
itself, such as elogind, is the manager of the seats of its flavor, so a node of this port beside
it is an error of its adapter: a flavor has one manager of its seats. The port is for a flavor
whose login manages none, a login whose interface states the `omission` of its `seats`.

A graphical session reaches the manager through the grant `seat.use` of its account, which the
authorization of the flavor realizes as the adapter states it.
