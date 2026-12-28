# Tools of the unlocker

The part `tools` of the adapter `linux_unlocker`: the programs of its initramfs that belong to the
unlocker itself, `busybox` and `kexec`, each linked statically against musl through `early_program`
of the platform, so the image contains no C library and no shared library and the flash retains room
for it. Every other program of the image comes from the part of the start that calls it, the
opening of the unlocking, a layer below the boot files or the verification of the signature.
