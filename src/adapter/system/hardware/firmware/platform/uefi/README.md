# UEFI

The adapter `uefi` of the port `system.hardware.firmware.platform`: a firmware that starts a
program from the EFI system partition of a disk, as UEFI does, so its interface states the start
`efi_application`. A bootloader for it, such as `grub_efi` or `limine`, locations that program on every
EFI system partition its pool states.

The variables of the firmware are its own business, so it offers an invocation of the program
`firmware-variables` in the phase `start` as its realization in the channel `root` of the interface
linux, which a flavor without a reader of that channel never receives. After the activation, which
writes the modules of the kernel, and after every mount of the start, that invocation mounts
efivarfs at `/sys/firmware/efi/efivars` where the firmware offers it,
where `/sys/firmware/efi` exists, loading its module first with `modprobe`, since the kernel does
not load the module of a file system by itself where it finds no `/sbin/modprobe`. So every
machine and the system in memory of a deployment read and write the variables of the firmware,
such as the entries of a flavor the firmware starts, and no other port knows them. Since the
phases of the bootloader follow those every flavor offers, the start of a bootloader that removes
an attempt of the firmware finds the variables mounted.
