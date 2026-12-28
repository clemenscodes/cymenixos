# Memory machine

The files of the configuration of the system in memory into which `cymenixos deploy` brings a machine through
kexec, as the owner decided on 2026-12-04, so `cymenixos install` brings its disks into the format
the machine declares. It is the same for every machine: its root is squashfs in a pool `memory` on
the disk `memory`, written by the adapter `memory_image`, so the system lives in memory alone and
touches no disk of the machine; its one flavor `console` runs runit, eudev, svlogd, the GNU
userland, the service `status` of the part `status` on the `terminals` it receives, which offers no
login there and shows the addresses and the host key, dbus, polkit with the stack of authentication
`linux_pam` its confirmation needs, pcscd and the hardware token `yubikey`, so the installation
reaches a card plugged into the machine through `libykcs11` as the card `here` of its race and the
FIDO2 of a key through `libfido2`, the server of the card `p11_kit` as a service of the machine on
`/run/user/0/p11-kit/pkcs11`, which the deployment forwards to its client, the agent of keys
`gnupg`, whose pinentry asks the agent of GnuPG that the deployment forwards from its client for
the PIN of a key plugged in here, so the race of the cards
of the client reaches the card plugged into this machine, with the account `owner`, whose
preferences make the roles of the flavor instances, and the owner needs no second machine for
the card, and Nix,
asks for a lease with
udhcpc, and admits root through dropbear with the `authorized_keys` it receives alone, with the
`remote_forwarding` `true`, so `cymenixos deploy` forwards the socket of pcscd of the account
and the install decrypts the keys of the machine with the card of that account. Its host name
is the host name of the machine, or `cymenixos-memory` where the machine states none, which avahi
announces with its addresses through multicast DNS on IPv4 and IPv6, in the domain of the
discovery of the machine, beside the cache of names `nsncd`, so the deployment finds the system in
memory under the name the installed machine announces, such as `oro.local`, whatever address its
lease gives it, and dropbear answers on IPv4 and IPv6 alike. Its kernel starts with `nomodeset`, so no driver of a GPU, amdgpu among
them, probes the GPU, whose firmware the system in memory does not contain: amdgpu reads the table
of the IP blocks from VRAM and requests the firmware of the PSP before it would reset a GPU that a
kexec handed over, so a probe without that firmware would leave the GPU half touched. The screen
retains the framebuffer of the firmware.

A machine states its `processor`, the adapter of its microcode such as `intel`, the `terminals` of
its console, such as `tty1` for a machine without a serial port, and the `authorized_keys`, such as
the keys of the endpoint of its unlocking, the cards of the owner, and its `network_interfaces`, the
interfaces of the machine with their wake, so the system in memory arms the wake of every such
interface at its shutdown, as the machine does, and `cymenixos deploy --cold-start` can start the
installed system of a machine that wakes by `magic_packet` from a cold start: the system in memory
powers off and the deployment wakes it. Its `ethernet` is every wired network of the default flavor
of the machine that declares a fixed address, so the system in memory takes the address the
machine declares, and udhcpc joins every other wired network through DHCP. Its `extension` adds
ports to the flavor, such as the guest drivers of a virtual machine.

Every adapter is stated in the files of this directory, a configuration in the form of a machine
flake whose root is `default.nix`, which `configuration` of the platform resolves. The part
`machine_configuration` lays the values of the machine over it: the processor, the network
interfaces, the host name and the domain of its discovery, the keys of root, the invocations of the service `status` and the extension. The part
`status` is the program of that service. `platform.machine` assembles the configuration, and
`disk_image` of the platform writes its image.
