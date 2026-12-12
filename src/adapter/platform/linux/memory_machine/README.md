# Memory machine

The configuration of the system in memory into which `cymenixos deploy` brings a machine through
kexec, as the owner decided on 2026-12-04, so `cymenixos install` brings its disks into the format
the machine declares. It is the same for every machine: its root is squashfs in a pool `memory` on
the disk `memory`, written by the adapter `memory_image`, so the system lives in memory alone and
touches no disk of the machine; its one flavor `console` runs runit, eudev, svlogd, the GNU
userland, the service `status` of the part `status` on the `terminals` it receives, which offers no
login there and shows the addresses and the host key, dbus, polkit and Nix, asks for a lease with
udhcpc, and admits root through dropbear with the `authorized_keys` it receives alone, with the
`remote_forwarding` `admission`, so `cymenixos deploy` forwards the socket of pcscd of the person
and the install decrypts the keys of the machine with the card of that person. Its host name
is `cymenixos-memory`. Its kernel starts with `nomodeset`, so no driver of a GPU, amdgpu among
them, probes the GPU, whose firmware the system in memory does not contain: amdgpu reads the table
of the IP blocks from VRAM and requests the firmware of the PSP before it would reset a GPU that a
kexec handed over, so a probe without that firmware would leave the GPU half touched. The screen
keeps the framebuffer of the firmware.

A machine states its `processor`, the adapter of its microcode such as `intel`, the `terminals` of
its console, such as `tty1` for a machine without a serial port, and the `authorized_keys`, such as
the keys of the endpoint of its unlocking, the cards of the owner, and its `network_interfaces`, the
interfaces of the machine with their wake, so the system in memory arms the wake of every such
interface at its shutdown, as the machine does, and `cymenixos deploy --cold-start` can start the
installed system of a machine that wakes by `magic_packet` from a cold start: the system in memory
powers off and the deployment wakes it. Its `extension` adds ports to the
flavor, such as the guest drivers of a virtual machine. `platform.machine` assembles the
configuration, and `disk_image` of the platform writes its image.
