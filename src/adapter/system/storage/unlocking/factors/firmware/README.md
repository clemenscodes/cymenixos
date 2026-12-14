# Firmware

The adapter `firmware` of the port `system.storage.unlocking.factors.(factor)`: the content of the
flash of the machine, read whole from its `image`, `/dev/mtd0` by default, the device the driver
`spi-intel-pci` of the kernel offers for the flash of an Intel chipset, read only, which the
initramfs loads from its `modules`, `spi_intel_pci` by default. Its interface
states the key `firmware` with that path as its `source`. The firmware alone yields no key: the
unlocking `cryptsetup` realizes it in a conjunction with a passphrase and a card, whose key is the
SHA-256 of the passphrase, a newline, the hmac-secret of the card in base64, a newline and the
SHA-256 of the image in hexadecimal, in hexadecimal. So a flash whose content changed, by a writer
or by an attacker, derives another key and opens nothing, and every new image of the flash needs a
slot of its own before it is written, which `cymenixos enroll --firmware-image` derives from the
file of that image.

Its interface states as well the `kernel` of an early image that reads the flash, such as the
image of the bootloader that opens the disks before it starts the kernel: the options `MTD`, `MTD_SPI_NOR`, `SPI`, `SPI_MEM` and
`SPI_INTEL_PCI`, built in, since such a kernel loads no module.

In a machine that QEMU emulates it offers in the channel `emulation` to read `/sys/class/block/sda/size`, which the installer and the unlocker read alike, in place of the flash that QEMU does not have, and as its refusal `/sys/class/block/sda/ro`, an image other than the one the enrollment read.
