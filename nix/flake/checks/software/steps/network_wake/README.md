# Network wake

A step of the check `software`: the generation of a machine of the platform Linux with an interface of e1000 whose hardware address the
machine states as its interface `wired` with the wake `magic_packet`, and with the remote shell
`dropbear` behind a port QEMU forwards. Once the login prompt appears, the check logs in over SSH,
finds the interface by its hardware address, whatever name the device manager gave it, and fails
unless `udevadm test` of that interface shows that the rule of `network_wake`, which the
connection `udhcpc` contributes to the device manager, runs `ethtool -s <interface> wol g` for it,
as eudev 3.2 reports it, `run: '...'`, and as eudev 3.3 does, `Set command: ...`.

The step checks the command and not the state of the card, since no card QEMU emulates keeps a
wake: e1000 lacks the power management of PCI and refuses it, and e1000e and igb offer none. The
wake itself shows on a machine with a real card.
