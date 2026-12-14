# Platform

The port `system.platform`, which every machine requires: the platform that wires the selected
adapters of every other port into a running system, as the owner decided on 2026-12-13. Its
adapter `linux` wires them into a running Linux, and an adapter for Windows or macOS would wire the
same ports into its own system, so no other port notices which platform a machine names. A change of
its adapter needs a new installation.

It depends on the flavors and the accounts of the machine, on the kernel, the initramfs, the
init, the authorization and the account services of every flavor, and on the disks, and reads only
their interfaces. Its interface is the composed machine: the `generation`, the derivation a
transition installs, the `default_flavor`, the boot entry of every flavor in `flavors`, their
order with the default first in `flavor_order`, the homes of every account by flavor in `homes`,
the manifest of every flavor in `manifests`, what the `bootloader` places, or `null` without one, and the
`command` of the default flavor. A machine without a node of this port has no generation, an error
at `system.platform`.
