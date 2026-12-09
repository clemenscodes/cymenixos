# Software

The single large check of everything that is software, as the decision of the owner of 2026-12-09
in `docs/ROADMAP.md` states: one virtual machine walks through the generations of its steps,
through `emulation.walk`, on one disk of virtio, started through GRUB as the payload of Libreboot.
Each step below `steps` is the generation of a machine of its own, and the check boots the first
and hands each to the next with `cymenixos boot` and a restart of the guest, so a step tests its
own adapters without the others and every step runs in the same machine.

The network of the machine is an interface of e1000 with the hardware address
`52:54:00:12:34:56` behind QEMU, whose port 22 QEMU forwards to the port 2222 of the host, for the
steps that reach the machine over SSH.
