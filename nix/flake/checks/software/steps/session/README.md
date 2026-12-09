# Session

A step of the check `software`: the generation of a machine of the platform Linux whose flavor `desktop` starts Hyprland for alice
through greetd, with elogind as its login, which also offers the login on the serial console,
dbus as the message bus and polkit as the authorization, which grants alice `graphics.use` and
`power.reboot` in an active local session. A program service of the machine probes that Hyprland
runs, that elogind knows the session of alice, that elogind keeps its state below `/run/elogind`
and no directory `/run/systemd` exists, that polkit responds, that the program of the action
`suspension` the login states in its interface exists in the machine, that the grant of alice lets
her reboot and not power off the machine, and that `cymenixos rights alice` lists both of her
grants with their condition and their mechanism, which it reads from the manifest of the flavor
generation the machine runs, with its instances, its grants and its homes, and reports each on the
serial console. The step reads that action from the interface of the login of
the same machine without its probe, since the probe cannot name a program of the machine it is a
part of. Hyprland, loginctl and the programs of polkit come from the packages of the platform, the
ones the machine runs, since only the libseat of the platform finds the session of alice through
elogind. The step fails unless the console states all seven within 20 seconds from the start of
QEMU, or as soon as greetd reports an error. The configuration of Hyprland in Lua is foreign code
in `foreign_code`.
