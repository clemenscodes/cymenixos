# coreboot image

The saved image of a flash in QEMU onto which `flash_image` writes the flash of a machine, as the
writer does onto the image saved from the flash of a machine: coreboot of the release of the
toolchain `coreboot-toolchain.i386` of nixpkgs, built from the source that toolchain is built from,
beside `3rdparty/vboot` at the commit that release pins, since the tools of CBFS need it, for the
board `emulation/qemu-i440fx`, 16 MiB large and without a payload, since the writer adds GRUB as
`fallback/payload`. It sets up a linear framebuffer on the standard VGA of QEMU, as libgfxinit does
on a laptop, and its CBFS contains `vgabios-virtio.bin` of QEMU as `pci1af4,1050.rom`, the option
ROM coreboot looks up for the display of virtio.

One change fixes coreboot for QEMU itself. On QEMU, coreboot takes the ACPI tables of QEMU, whose
DSDT already describes every processor and every device of PCI, and adds an SSDT of its own that
declares the tables of coreboot. coreboot then runs the generator of its SSDT over that same table:
it writes the processors a second time, beside those of QEMU, with the same identifiers, names the
display by a scope the DSDT of QEMU lacks, and leaves the checksum it computed before, so Linux
reports duplicate `_UID`s, an unresolved symbol and a wrong checksum. The image drops that call, so
the SSDT declares the tables of coreboot alone, as its own comment says.
