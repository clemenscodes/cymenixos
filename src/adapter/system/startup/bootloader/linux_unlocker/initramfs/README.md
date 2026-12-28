# Initramfs of the unlocker

The part `initramfs` of the adapter `linux_unlocker`: an archive of cpio compressed with xz, so it
fits the flash, whose `/init` is the unlocker the README of the adapter describes, with `busybox`
and `kexec` of the part `tools`, every program of the opening, the layers and the verification at
`/bin` by its name, and, where boot files are signed, the public keys of their signature below
`/etc/unlocker/keys`. It defines a function to open and one to close every layer, which receive
`/boot` as their argument, and opens them in their order once the opening opened the locations.
