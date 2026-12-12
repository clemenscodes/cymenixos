# Linux unlocker

The adapter `linux_unlocker` of the port `system.startup.bootloader`, for a machine whose whole disk
is encrypted, so no bootloader on the disk could start it: a kernel and an initramfs that the
firmware starts from its own flash, as Libreboot with its payload `unlocker` does, whose platform
states the start `kernel_payload`. Its interface states that `payload`, the `kernel` of the part
`kernel`, the `initramfs` of the part `initramfs` and the `command_line`, a console for every entry
of its setting `console`, `tty0` by default, which the coreboot of the flash adds in place of GRUB.

The unlocker needs the unlocking of the machine as a dependency, whose policy is a passphrase
together with cards and, where it names one, the firmware: it asks the passphrase on the console,
derives the keys of every card that answers through `linux.card_key`, the same shell the initramfs
of the machine runs, so a key derives the same in both, mixes in the SHA-256 of the image of the
firmware where the enrollment names one, and tries every key on every device that has a header of
LUKS, three passphrases at most before it waits ten seconds and asks again. It then activates every
group of LVM without a device manager, mounts the volume of the boot files, which must be a volume
of LVM, read only at `/boot`, so every path of the menu resolves as on the machine, and reads the
menu.

The menu is `/boot/unlocker/menu`, a line per entry, the word `entry`, the identifier, the title,
the kernel and the initramfs below `/boot`, where it mounts the volume of the boot files, and the
parameters, separated by tabulators, which the transition writes
from the templates of the interface: the entry `default`, the newest entry of every other flavor by
the name of its flavor and every entry of every flavor as `<flavor>-<ordinal>`. Where
`/boot/unlocker/environment` names a `next_entry`, as `cymenixos next` writes it, the unlocker
empties it on the volume and starts that entry once; otherwise it shows the menu for the `timeout`
of the menu, starts the entry a person types by its number, or `default`, and offers `s`, a shell,
only now that the passphrase and a card opened the disk, and `r`, a restart. Every entry that fails
gives way to the next one, and where none starts the machine restarts after 30 seconds.

An entry starts through kexec with its kernel, its parameters and its initramfs, behind which the
unlocker appends an archive with the key at `/run/cymenixos/unlocking.key`, so the initramfs of
the machine opens the disk with that key and asks nothing again. Before kexec it deactivates the
groups and forgets the key.

Its setting `signature`, none by default, names the `public_keys` and the `signer` of signatures of
the boot files: with it, every activation signs the boot files and the menu as the menu of GRUB
does, and the unlocker starts only a menu, a kernel and an initramfs whose signature `gpg` verifies.
A disk encrypted whole lets no one write the boot files without the key, so a machine may leave the
signature out, and the flash keeps the room of `gpg`. Boot files on another device than a volume of
LVM, a firmware that starts no `kernel_payload` and an unlocking that enrolls no card are errors.
