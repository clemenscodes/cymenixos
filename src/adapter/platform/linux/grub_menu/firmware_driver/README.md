# Firmware driver

The part of the menu of GRUB that makes the firmware load drivers of UEFI before it starts GRUB,
such as `ext2_x64.efi` of the package `efifs`, so the firmware reads the file system of the boot
files itself. Its caller hands it the paths of the images, as the setting `firmware_drivers` of
`grub_efi` does, and only a GRUB with an EFI system partition has it. It yields two steps of the
plan `signature`.

`firmware driver placement`, the program `firmware-driver-placement`, runs before the step
`boot_signature` and copies every image to `EFI/cymenixos/drivers/<name>` on the EFI system
partition, beside a file `<name>.origin` that keeps the path of the image in the store, so a driver
whose image did not change keeps its file, and with it its signature. A machine without drivers has
no such step.

The step `boot_signature` of the part `signature` then signs every driver in that directory that
the certificate of the `efi_signer` or one of the `efi_certificates` does not verify yet, in the
same run and with the same card and PIN as GRUB and the kernels, so the firmware loads them under
Secure Boot and no second session of signing exists.

`firmware driver registration`, the program `firmware-driver-registration`, follows the signature
and writes the variables of the firmware itself, through efivarfs, so every entry has exactly
the bytes it states, `LOAD_OPTION_FORCE_RECONNECT` among them, without which the firmware of oro,
an AMI firmware on a board of MSI, neither loaded nor measured a driver. The driver at the position
`n` of the list is `Driver<C000 + n>`, an `EFI_LOAD_OPTION` with the attributes `LOAD_OPTION_ACTIVE` and
`LOAD_OPTION_FORCE_RECONNECT`, `0x00000003`, the length of its list of device paths, the description
`CymenixOS driver <name>` in UTF-16 with its terminating zero, and the full device path of the copy:
the path of the EFI system partition from the root of PCI down to the node of the hard drive, which
its part `device_path` derives from sysfs, the node of the file `\EFI\cymenixos\drivers\<name>` in
UTF-16, and the node of the end. The program writes each variable
with the attributes non volatile, boot service and runtime in a single write, after it lifts the
immutable flag efivarfs sets on an existing variable, and writes nothing where the variable already
contains those bytes. `DriverOrder` then contains exactly these entries, in this order, and is written
only where it differs. Every variable `Driver####` whose description starts with `CymenixOS driver`
and that no driver states any more is removed, and every copy and file of origin without its driver,
and the directory once it is empty, so a machine without drivers removes all of them, `DriverOrder`
with them. A machine where the directory does not exist, which never had such a driver, reads no
variable of the firmware at all. A machine without EFI variables, such as an installer that writes
the disks of another machine, keeps the copies, and the step states that in one line. An EFI system
partition whose path `device_path` cannot name is an error. No step touches `BootOrder`.

The step `firmware entry removal` of the part `firmware_entry` keeps the directory `drivers`, so no
flavor of the firmware may be named `drivers`.
