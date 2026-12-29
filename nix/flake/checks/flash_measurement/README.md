# The gate of the measurement of the flash

The gate builds the image of coreboot for the ThinkPad W541 that `flash_protection` builds, writes
the descriptor of the image of Libreboot into it, and measures it with the `measurement` of the
factor `firmware`, in bash, in the busybox of the initramfs and in the static busybox of the image
of the bootloader.

`regions.sh` demands that a fresh image measures as its plain SHA-256, from a file and from the
standard input of the shell, as the client sends the measurement over SSH. A changed byte at the
start, in the middle and at the end of `RW_MRC_CACHE`, and a region filled with other content, must
change nothing. One changed byte in the descriptor, the region of the Ethernet controller, the
region of the management engine, the unused space of the BIOS, the byte before and the byte after
`RW_MRC_CACHE`, the map and the start, the middle and the end of `COREBOOT` must each change the
digest or end the measurement, and so must a map copied into `RW_MRC_CACHE` and a map that names
the code as `RW_MRC_CACHE`. A map whose `RW_MRC_CACHE` covers the map or ends after the image, an
empty image and an absent image are errors. An image without a map measures as its SHA-256.

`slots.sh` runs the programs `luks-creation`, `luks-addition` and `luks-removal` of the adapter
`cryptsetup` on a volume of LUKS in a file, for two cards and three images. The creation with the
keys of the cards alone yields exactly one slot for each card. It then demands of a change of the
firmware that a key that opens nothing adds no slot, that the former image is not removed before
the new one opens the volume, that both open it after the addition, that a second addition adds
nothing, that a valid key is never removed, and that after the removal the new image alone opens
the volume. A third image opens it at no time.
