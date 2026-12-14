# Load option

What the parts `firmware_driver`, `firmware_entry` and `measurement` of the menu of GRUB and the
program `memory_start` of the platform share to
name a file to the firmware and to write the entries of the firmware themselves, through efivarfs.

`text` is the shell functions of the encoding: a number in little endian of a width in bytes, a
text in UTF-16 or in ASCII, a GUID in the order of its bytes in UEFI, `efi_path`, a path below the
root of a file system with backslashes, `file_node`, the node of a file of a device path, and
`load_option`, an `EFI_LOAD_OPTION` from its attributes, its description, its device path and its
optional data, a command line in UTF-16 without a terminating zero, as the stub of the kernel hands
it on and the measurement predicts it. Beside them it contains the functions of the variables of the
firmware: whether a machine has them, the bytes of a variable without its attributes, its write
with the attributes non volatile, boot service and runtime in a single write, after the immutable
flag efivarfs sets on an existing variable is lifted, which reports a refusal of the firmware, such
as a full NVRAM, instead of ending, and its removal.

`device_path` is the program `firmware-device-path`: it takes the directory of a block device in
sysfs and prints the full device path of UEFI of that device in hexadecimal, from the root of PCI
down, as the firmware names the device itself and as the shell of UEFI writes it with `bcfg driver
add`. The firmware of oro, an AMI Aptio on a board of MSI, ignores an entry `Driver####` whose path
starts at the node of the hard drive and loads one whose path starts at the root of PCI.

For a partition it walks the canonical path of the partition below `/sys/devices`:

- the root of PCI, `pci0000:00`, is the node `PciRoot` of ACPI, `02 01 0C00 D041030A` and the
  `_UID` of its `firmware_node` as a 32 bit number;
- every bridge or device of PCI, such as `0000:00:17.0`, is the node `Pci`, `01 01 0600`, its
  function and its device, one byte each;
- the transport below the last device of PCI: `ataN` is the node `Sata`, `03 12 0A00`, the port of
  the HBA, the `port_no` of the port of libata less one, `FFFF` for a disk without a port
  multiplier, and the logical unit of its SCSI address; `nvme` is the node `NVMe`, `03 17 1000`, the
  `nsid` of the namespace and its `eui`, eight bytes in their order, or zeros; `virtioN`, a disk of
  virtio as QEMU offers it, has no node of its own, as OVMF names it;
- the partition is the node of the hard drive, `04 01 2A00`, its number, its first sector and its
  count of sectors in the logical sectors of its disk, its partition GUID of GPT and `02 02`.

For a linear volume of LVM, a device of the device mapper whose identifier is `LVM-` and the 64
characters of the identifiers of its group and of its volume, on exactly one partition, it prints
the path of that partition followed by the node the volume driver of the platform appends for the
volume, `VenMedia`, `04 03 3A00`, the GUID `bf9adcd7-9cf2-4f67-974b-817efee36bb6` and the 38
characters of the identifier of the volume in ASCII, with its dashes, as `lvs -o lv_uuid` prints
it.

Every other device ends the program with the status 3 and a line that names it: USB, a port
multiplier, a partition without GPT, a device of the device mapper that is no volume of LVM, such as
a volume of LUKS, a volume of LVM on several devices or on such a volume, and a dataset of ZFS. The
derivation runs the program before it offers it, each from a tree of sysfs the build writes: a disk
of SATA behind `0000:00:17.0` on the port `ata1` must yield the path that the firmware of oro
measured for its entry, a disk of NVMe behind the bridge `0000:00:01.2` its path with the
namespace 1 and its EUI-64, a volume of LVM on that disk its path and the node of the volume, and a
volume of LUKS, a volume of LVM on it and a disk of USB must be refused; and the load option of an
entry with a command line must yield its bytes.

`file_system` yields the program `firmware-file-system` from `reading`, whether the firmware reads
the boot files, which the menu decides from the drivers of their file system, and `root`, the root
of that file system in the syntax of GRUB: it takes a mount point and prints the device path of the
file system there, the path of its block device, or for a dataset of ZFS, whose root ends with `@`,
the path of the first vdev that `zpool list -v -H -P` names for its pool, since EfiFs finds every
other vdev itself, or ends with the status 3 where the firmware cannot read it at run time, such as
a partition without GPT. Only for a dataset does the program contain the tools of ZFS. For a
bootloader whose boot files the firmware does not read, it always ends with the status 3.
