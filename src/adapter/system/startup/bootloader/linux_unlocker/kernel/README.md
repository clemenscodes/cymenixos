# Kernel of the unlocker

The part `kernel` of the adapter `linux_unlocker`: a kernel small enough for the flash, built from
`tinyconfig` and the options the unlocker needs, every driver built in, since it loads no module:
the serial console and the consoles of a framebuffer and of VGA, the keyboards of PS/2 and USB, the
hidraw of USB through which a card of FIDO2 answers, the identity of the firmware in `/sys/class/dmi/id`, the flash of an Intel chipset through
`spi-intel-pci` and MTD, read only, SATA through AHCI and NVMe, device mapper with dm-crypt for LUKS
and the volumes of LVM, ext4, the cryptography of the kernel that cryptsetup asks through its
sockets, and kexec, and the locks of files, asynchronous input and output and the timers of POSIX that libfido2, lvm and cryptsetup use. It has no network stack beyond the sockets of Unix and of that cryptography, no
network driver and no modules: its build fails where olddefconfig drops an option it names or builds
in `INET`, `NETDEVICES` or `MODULES`. Its output is the file `kernel`.
