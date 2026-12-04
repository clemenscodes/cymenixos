# Rescue kernel

The part `rescue_kernel` of the adapter `coreboot`: a kernel small enough for the flash, built from
`tinyconfig` and the options a rescue needs, with every driver built in, since the rescue loads no
module: the serial console, the console of a framebuffer that coreboot set up and of VGA, the
keyboards of PS/2 and USB, the wired network cards of Intel, `e1000` of QEMU and `e1000e` of a
ThinkPad, SATA through AHCI with the disks of SCSI that it creates and NVMe, the mass storage of
USB, device mapper with dm-crypt, ext4, pseudo terminals for SSH, kexec, which starts the system of
a deployment, and an initramfs compressed with zstd. Its output is the file `kernel`.
