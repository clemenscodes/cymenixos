# Kernel

The port `flavors.(flavor).startup.kernel`: the kernel of a flavor. Its settings are what every
kernel of the flavor realizes the same way, whichever adapter builds it: its `parameters`, its
`modules`, those it loads at the start (`start`), the text of their options (`configuration`) and
those it refuses (`refusals`, `snd_pcsp` by default), and its `tunables`, each a name of sysctl and
its value, and its `firmware_entry`, false by default, which states that the firmware starts the
kernel of the flavor itself, through an entry of its own, beside the menu of the bootloader, so no
program but the kernel authenticates the start: every adapter hands the name of its flavor to the
bootloader as one of its `firmware_entries` then. A switch of the adapter keeps them. It receives
the parameters, the modules other ports refuse and their tunables, and its interface states its
image, its modules and its parameters.