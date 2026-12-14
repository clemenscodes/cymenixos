# Hyprsunset

The adapter `hyprsunset` of the role `flavors.(flavor).session.desktop.night_light`: hyprsunset,
which changes the color temperature and the brightness of the displays through the protocol of the
color transformation of Hyprland, so it reaches the displays only in a session whose compositor
serves that protocol. It runs as `hyprsunset --identity`, the service `hyprsunset` of the
graphical session of its user, so the light starts neutral and the service starts it again where
it ends with the compositor. The programs of its user receive hyprsunset. It offers its program, its service and its control
protocol as its realization in the channels `home` and `desktop` of the interface linux.

It requests the control protocol `hyprland_socket` of the desktop of its user, through its
realization in the channel `desktop`, so a desktop whose compositor serves another
protocol refuses it with an error, and it never asks which adapter the desktop has. Its interface
states the range of the settings of its node and four programs that reach the running hyprsunset
over that protocol through `hyprctl`, the client of the protocol, from the package of its setting
`client`, the package of Hyprland by default: `night-light-temperature` sets the temperature in
Kelvin through `hyprsunset temperature`, `night-light-identity` returns to neutral through
`hyprsunset identity`, `night-light-brightness` sets the brightness in percent through
`hyprsunset gamma`, and `night-light-status` exits with success where `hyprsunset gamma` responds
with a number, so the service is up. Its setting `package` names hyprsunset itself.
