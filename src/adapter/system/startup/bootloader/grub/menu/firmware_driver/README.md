# Firmware driver

The part of the menu of GRUB that makes the firmware load the drivers of UEFI that read the storage
of the boot files before it starts anything, so the entries of the firmware start every generation
from the boot files themselves, as the part `firmware_entry` states. Only a GRUB with an EFI system
partition, `grub_efi`, has it.

The menu of GRUB takes, through its `file_reading`, the record of `file_systems` whose mount point is
the mount point of the boot files, as the part `boot_file_system` of the family of the file systems
states it, and hands its drivers to this part in their order and each once, so the volume driver of
a volume of LVM comes before the driver of EfiFs of the format, such as `ext2_x64.efi`. A record
whose drivers are none, as on a volume of LUKS, or no record at all leaves the part without
drivers, and the firmware then does not read the boot files. It yields the invocations of the
placement and of the registration, which the menu lists in the phase `signature`.

A firmware may hang at every start while it loads a driver, as the AMI firmware of oro did with the
volume driver and EfiFs, and only the hands of the owner bring it back. So no variable `Driver####`
is ever written for a set of drivers that nobody tried on that firmware: the menu uses the drivers
only where the setting `firmware.confirmed_drivers` of the bootloader names exactly their file
names in their order, such as `[ "lvm_x64.efi" "ext2_x64.efi" ]`, which the owner states for a
machine once a start with that set succeeded there, after a manual test such as loading them from
the shell of UEFI. By default it names none, so a machine whose boot files need drivers places
none, its registration removes every `Driver####` of CymenixOS, its entries of `DriverOrder` and every
copy, and
the firmware reads no boot files, so every entry of a flavor of the firmware starts from its copies
on the EFI system partition, as the part `firmware_entry` states. A set that changes, a driver
added, removed or reordered, is no longer the confirmed one and is removed the same way until the
owner confirms it again. A machine whose boot files need no driver, such as vfat on a partition,
needs no confirmation.

The placement, the program `firmware-driver-placement`, runs before the program
`boot-signature-files` and copies every image to `EFI/cymenixos/drivers/<name>` on the EFI system
partition, beside a file `<name>.origin` that keeps the path of the image in the store, so a driver
whose image did not change keeps its file, and with it its signature. A machine without drivers has
no placement.

The program `boot-signature-files` of the part `signed_files` then hands every driver in that directory to
the program `image` of the signing of the start, which signs the ones its certificates do not verify yet, in the
same run and with the same card and PIN as GRUB and the kernels, so the firmware loads them under
Secure Boot and no second session of signing exists.

The registration, the program `firmware-driver-registration`, follows the signature
and writes the variables of the firmware itself, through efivarfs, so every entry has exactly
the bytes it states, `LOAD_OPTION_FORCE_RECONNECT` among them, without which the firmware of oro,
an AMI firmware on a board of MSI, neither loaded nor measured a driver. The driver at the position
`n` of the list is `Driver<C000 + n>`, an `EFI_LOAD_OPTION` with the attributes `LOAD_OPTION_ACTIVE` and
`LOAD_OPTION_FORCE_RECONNECT`, `0x00000003`, the length of its list of device paths, the description
`CymenixOS driver <name>` in UTF-16 with its terminating zero, and the full device path of the copy:
the path of the EFI system partition from the root of PCI down to the node of the hard drive, which
`firmware-device-path` of the part `load_option` derives from sysfs, the node of the file `\EFI\cymenixos\drivers\<name>` in
UTF-16, and the node of the end. The program writes each variable
with the attributes non volatile, boot service and runtime in a single write, after it lifts the
immutable flag efivarfs sets on an existing variable, and writes nothing where the variable already
contains those bytes. `DriverOrder` then contains these entries, in this order, followed by every
entry of the order before whose `Driver####` is no driver of CymenixOS, such as one of the maker of
the board, and is written only where it differs. Every variable `Driver####` whose description starts with `CymenixOS driver`
and that no driver states any more is removed, and every copy and file of origin without its driver,
and the directory once it is empty, so a machine without drivers removes all of them and keeps in `DriverOrder`
only the drivers of others, removing it where none remain. A machine where the directory does not exist, which never had such a driver, reads no
variable of the firmware at all. A machine without EFI variables, such as an installer that writes
the disks of another machine, keeps the copies, and the registration states that in one line. An
EFI system partition whose path `firmware-device-path` cannot name is an error. No program of this
part touches `BootOrder`.

The program `firmware-entry-removal` of the part `firmware_entry` keeps the directory `drivers`, so no
flavor of the firmware may be named `drivers`.
