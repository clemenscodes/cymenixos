# Tools of the unlocker

The part `tools` of the adapter `linux_unlocker`: the programs of its initramfs, every one linked
statically against musl, so the image contains no C library and no shared library, and the flash
keeps room for it: busybox, cryptsetup with the cryptography of the kernel as its backend instead of
OpenSSL, lvm, kexec, `fido2-assert` of libfido2, built without pcsclite, with libudev-zero in place
of a device manager, since the unlocker names the device of hidraw itself, and with a libcbor without
link-time optimization, whose slim objects a static link cannot read, and `gpg` of a minimal GnuPG,
which the unlocker takes only where boot files are signed.
