# Linux

The adapter `linux` of the port `system.platform`. It wires the selected adapters into a running
Linux: it reads the channels `home`, `root`, `initramfs` and `bootloader` of the interface `linux`
beside the interfaces its port depends on, and composes from them the generation of the machine, a
farm of links with `flavors.json`, the `reference.json` and `reference.html` of the reference its
assembly hands it, the program `cymenixos`, the `storage.json` of the disks where they state one,
and one generation of every flavor below `flavors`. The generation of a flavor contains the
entries of its init, its kernel, its initramfs, the modules of its initramfs, the `boot.json` of
its bootloader where the machine has one, whose `card_signature` states whether cards sign the
boot files, the `manifest.json` of the flavor, every instance of the
manifest of the flavor with the grants of its authorization and the entries of the home of every
account, and the generation of the home of every account below `homes`. The boot entry of a flavor
adds the parameter of its activation to the parameters of its kernel, and the command is composed
from the offers of the channel `root` of the default flavor. A home whose offers do not compose is
an error of the adapter.

Beneath its directory live the parts of the platform Linux, which the walk of the tree never
enters: the packages patched to the Filesystem Hierarchy Standard, the structures of the interface
`linux` and its channels, the home of an account, the command `cymenixos` in `command`, the system
in memory of a deployment in `memory`, the early archive and programs in `early`, the start of a machine in QEMU for the gates and the
checks of a machine flake in `emulation` and the other
parts that `library` hands every declaration as `cymenixos.linux`. `library` is what the flake offers
as `lib.<system>` and `legacyPackages.<system>`, as its `README.md` states.
