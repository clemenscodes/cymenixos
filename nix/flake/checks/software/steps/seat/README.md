# Seat

A step of the check `software`: the generation of a machine of the platform Linux whose flavor `desktop` has `agetty` as its login,
which manages no seat, `seatd` as its seat and no elogind, and starts Hyprland for alice through
greetd, which starts once seatd is ready. The authorization of polkit grants alice `seat.use`,
which makes her a member of the group of the socket of seatd, and `graphics.use`. pam_rundir
creates her runtime directory, since agetty creates none. A program service of the machine probes
that Hyprland runs, that no elogind runs, that Hyprland runs as alice and that seatd keeps open the
device of the graphics it opened for her session, and reports each on the serial console. The step
fails unless the console states both within 20 seconds from the start of its boot, or as soon as
greetd reports an error. Hyprland reads the configuration in Lua of the step `session`, foreign
code in its `foreign_code`.
