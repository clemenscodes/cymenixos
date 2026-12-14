# Xdg open

The adapter `xdg_open` of the port `flavors.(flavor).applications.associations.opening`:
`xdg-open` of the `package` of its settings, `xdg-utils` by default, in the profile of its user,
and as the `program` of its interface. It opens a link or a file in the application that
`.config/mimeapps.list` names for its media type, the file the associations of the account write.

Where the `route` of its port is `portal`, the session of its user has the variable
`NIXOS_XDG_OPEN_USE_PORTAL`, which `xdg-open` of nixpkgs reads, so it hands every link and every
file to the desktop portal. With the route `application` the session has no such variable.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
