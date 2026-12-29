# Firmware

The adapter `firmware` of the port `system.storage.unlocking.factors.(factor)`: the content of the
flash of the machine, read whole from its `image`, `/dev/mtd0` by default, the device the driver
`spi-intel-pci` of the kernel offers for the flash of an Intel chipset, read only, which the
initramfs loads from its `modules`, `spi_intel_pci` by default. Its interface
states the key `firmware` with that path as its `source` and with its `measurement`, the text of
`measurement/measurement.sh`. The firmware alone yields no key: the
unlocking `cryptsetup` realizes it in a conjunction with a passphrase and a card, whose key is the
SHA-256 of the passphrase, a newline, the hmac-secret of the card in base64, a newline and the
digest of the measurement in hexadecimal, in hexadecimal. So a flash whose content changed, by a
writer or by an attacker, derives another key and opens nothing. No digest is stored or compared, so
a changed flash and a wrong passphrase end alike.

## The measurement

The measurement is a script for the POSIX shell that receives the path of an image and prints one
digest. It is the SHA-256 of the whole image in which every byte of the region `RW_MRC_CACHE` is
0xff. Coreboot writes the result of its training of the memory into that region at the first start
after a flash and after a start whose saved training fails, so the region changes without anybody
who changes the firmware, and its content is data that coreboot checks itself. It is the only region
the measurement replaces: the descriptor, the region of the Ethernet controller, the management
engine, the map, the unused space and the code all count.

The region is filled and not left out, so every other byte retains its offset: an image that shifts
its content or names other bytes as `RW_MRC_CACHE` has another digest. An image fresh from a build
has an empty region, so it measures as its plain `sha256sum`.

The map of the flash names the region: the measurement reads the first FMAP of the major version 1
at a boundary of 16 bytes. A region that ends after the image or covers the map is an error, and so
is an image that is empty or unreadable; the unlocking then derives no key and says so on the
console. An image without a map or without the region is measured whole. The script needs `od`,
`grep`, `head`, `tail`, `tr`, `wc`, `cut`, `cat`, `mktemp`, `rm` and `sha256sum`, which busybox and coreutils with
grep both offer, and reads the image once into a private directory in memory. The gate
`flash_measurement` changes a byte in every region of a real image and demands the refusal or the
acceptance.

## The change of the firmware

The policy has no second way to the disks, so a new image is admitted while the former one still
runs, and the former one is removed last:

1. `cymenixos admit <host> --flake <flake>#<machine> --firmware-image <new image>` measures the
   flash of the running machine and the file. The key of the running firmware opens every volume,
   and each card gains a slot for the new image, which the machine tests at once. Where a card seals
   the secrets of the machine, the request prints its recipient for the new image. `cymenixos card
   reseal` with the former and the new recipient of every card seals the secrets for both, and the
   machine receives them with a switch before it restarts, since the key of a sealing derives from
   the firmware as well.
2. The new image is written to the flash.
3. Before the restart, the request of step 1 runs again with the same new image. It measures the
   flash as it is now and prints whether the flash measures as the image. Where it does, every card
   opens the disks with the written firmware. Where it does not, the writer wrote nothing, left a
   region as it was or wrote something else: the request admits the content of the flash as well, so
   the disks open after a restart, and `cymenixos admit` without an image prints the recipients of
   that content for the secrets. The former image can be written back instead.
4. The machine restarts and opens its disks. The slots of the former image exist until step 5, so
   the former image, written back, opens them as well.
5. `cymenixos revoke <host> --flake <flake>#<machine> --firmware-image <former image>` removes the
   slots of the former image. It refuses the image the machine runs, and it removes nothing unless
   every key of the running firmware opens every volume.

Its interface states as well the `kernel` of an early image that reads the flash, such as the
image of the bootloader that opens the disks before it starts the kernel: the options `MTD`, `MTD_SPI_NOR`, `SPI`, `SPI_MEM` and
`SPI_INTEL_PCI`, built in, since such a kernel loads no module.

In a machine that QEMU emulates it offers in the channel `emulation` to read `/sys/class/block/sda/size`, which the installer and the unlocker read alike, instead of the flash that QEMU does not have, and as its refusal `/sys/class/block/sda/ro`, an image other than the one the enrollment read.
