# Seatd

The adapter `seatd` of the port `flavors.(flavor).session.seat`: the daemon `seatd` of its
`package`, that of nixpkgs by default, which the init of the flavor runs as root as the service
`seatd`. It listens at `/run/seatd.sock`, which belongs to the group `seat`, opens the devices of
the graphics and of the input for the session that is active on its virtual terminal, and hands
them to it through `libseat`, so Hyprland and every other compositor that reads `libseat` finds it
without a setting. Its setting `log.level`, none by default, so seatd logs at its own level,
`error`, is one of `silence`, `error`, `information` and `debugging`, which the daemon receives
as its argument `-l`. The service is ready once its socket exists, so a display manager that orders
its service after the seat starts no session before it.

It offers its realization in the channels `services`, `authorization` and `root` of the interface
linux. It states to the authorization one realization: `seat.use` through the members of the group
`seat`, which it offers in the channel `root`, so an account reaches the socket only through a
grant of `seat.use`. A grant of `seat.administer` has no mechanism.

A login whose interface states that it manages the seats itself, such as elogind, is an error of
the adapter at its key `adapter`, since a flavor has one manager of its seats.
