# The gate of the boot volume

An installer in QEMU installs a target of UEFI whose `/boot` is a volume of LVM of 256 MiB with
the rule `growth`, a reserve of 16 MiB, steps of 128 MiB and a limit of 512 MiB, and whose
bootloader keeps one generation by its `retention`. Every generation of the gate brings the adapter
`padded_board` of `system.hardware.model` in its own `src`, with a file of random bytes in its
initramfs, so its boot files are large and its own. The target then boots the next generations with
`cymenixos boot`: the second, whose files do not fit, grows the volume; the third grows it to its
limit; the fourth fits only once the oldest generations left the menu and their files the volume;
and a fifth larger than the limit is refused, the menu and the boot files unchanged. The probe
fails at the first step that differs.
