# Device path

The program `firmware-device-path` of the part `firmware_driver`: it takes the directory of a
partition in sysfs, such as `/sys/class/block/sda1`, and prints the full device path of UEFI of that
partition in hexadecimal, from the root of PCI down to the node of the hard drive, as the firmware
names the partition itself and as the shell of UEFI writes it with `bcfg driver add`. The firmware
of oro, an AMI Aptio on a board of MSI, ignores an entry `Driver####` whose path starts at the node of
the hard drive and loads one whose path starts at the root of PCI.

It walks the canonical path of the partition below `/sys/devices`:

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

Every other transport, such as USB, a port multiplier, a disk of the device mapper or a partition
without GPT, is an error that names it.

The derivation runs the program before it offers it: a disk of SATA behind `0000:00:17.0` on the
port `ata1` must yield the path that the firmware of oro measured for its entry, a disk of NVMe behind
the bridge `0000:00:01.2` and the device `0000:02:00.0` its path with the namespace 1 and its EUI-64,
and a disk of USB must be refused, each from a tree of sysfs the build writes.
