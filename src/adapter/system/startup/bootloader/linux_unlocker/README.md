# Linux unlocker

The adapter `linux_unlocker` of the port `system.startup.bootloader`, for a machine whose whole disk
is encrypted, so no bootloader on the disk could start it: a kernel and an initramfs that the
firmware starts from its own flash, as Libreboot with its payload `kernel_payload` does, whose platform
states the start `kernel_payload`. Its offer in the channel `bootloader` states that `payload`, the `kernel` of the part
`kernel`, the `initramfs` of the part `initramfs` and the `command_line`, a console for every entry
of its setting `console`, `tty0` by default, which the coreboot of the flash adds instead of GRUB.

The unlocker knows no tool of the storage and no kind of a factor: it reads everything it runs from
the interfaces of other ports. The unlocking, its dependency, states its `early_opening`: the text
that defines `open_locations`, which asks the passphrase on the console, asks every card of the policy,
mixes in the firmware where the policy names it, as the unlocking and its factors derive the key in
the initramfs of the machine as well, and opens every encrypted device it finds, three passphrases
at most before the unlocker waits ten seconds and asks again. The file system at the mount point of
its setting `files` states, in the `file_systems` the bootloader receives, the `layers` below it, such as the
activation of a group of LVM and the import of a pool of ZFS, and its `early_mount`; the unlocker
opens every layer in its order and mounts the file system read only at `/boot`, so every path of the
menu resolves as on the machine, and reads the menu. Every program those texts call comes linked
statically from the part that states the text, and the kernel builds in every option and every
integration they state, such as ZFS. Boot files without layers or without an early mount, a firmware
that starts no `kernel_payload` and an unlocking without an early opening are errors.

The menu is `/boot/unlocker/menu`, a line per entry, the word `entry`, the identifier, the title,
the kernel and the initramfs below `/boot`, where it mounts the boot files, and the
parameters, separated by tabulators, which the transition writes
from the templates of its offer: the entry `default`, the newest entry of every other flavor by
the name of its flavor and every entry of every flavor as `<flavor>-<ordinal>`. Where
`/boot/unlocker/environment` names a `next_entry`, as `cymenixos next` writes it, the unlocker
empties it on the volume and starts that entry once; otherwise it shows the menu for the `timeout`
of the menu, starts the entry the owner types by its number, or `default`, and offers `s`, a shell,
only now that the passphrase and a card opened the disk, and `r`, a restart. The shell is the
rescue of the machine without a stick: a boot file system that does not mount or a menu without a
valid signature leaves a menu without entries, which still offers it, and the programs of the
layers reach the opened disk. Its prompt is `rescue # `, and where it ends, the
unlocker starts the entries as after the menu. Every entry that fails
gives way to the next one, and where none starts the machine restarts after 30 seconds.

An entry starts through kexec with its kernel, its parameters and its initramfs, behind which the
unlocker appends an archive of what the opening left for the initramfs of the machine below
`/tmp/handover`, so that initramfs opens the disk again and asks nothing. Before kexec it closes
every layer in the reverse order and forgets what it handed over.

Its setting `signature`, none by default, names the `public_keys` and the `signer` of signatures of
the boot files, and needs the port `system.startup.signature`: every activation signs the boot
files and the menu with the program `file` of its `signing`, and the unlocker starts only a menu, a
kernel and an initramfs that the `verification` of that port verifies with the public keys, which
the image contains below `/etc/unlocker/keys`. Its work states `card_signature`, true where that
program `file` signs with cards. A disk encrypted whole lets no one write the boot
files without the key, so a machine may leave the signature out, and the flash retains the room of
the verification.

It reads the values the selected adapters offer in the channel `boot` of the interface `linux`.

In a machine that QEMU emulates it offers in the channel `emulation` a menu that waits one second,
a console on `tty0` and `ttyS0`, no signature, since it asks a card of the owner, and the inputs
that reach its shell of rescue, `s` at `Entry: ` and a command at `rescue # ` that prints `rescue:
<mount point> mounted` where its boot files are mounted. It types `exit` only once the console
showed that report: the end of the shell hangs up its terminal, which discards what the serial line
has not sent yet, so a shell that ends in the same line may cut the report off.
