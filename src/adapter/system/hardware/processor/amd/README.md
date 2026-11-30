# AMD

The adapter `amd` of the port `system.hardware.processor`: an AMD processor. In every flavor, it
prepends the update of its microcode, `amd-ucode.img` of `microcode-amd`, to the initramfs, so the
kernel loads it before anything else runs, and loads the module of the kernel for its
virtualization.
