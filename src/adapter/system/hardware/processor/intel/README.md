# Intel

The adapter `intel` of the port `system.hardware.processor`: an Intel processor. In every flavor,
it prepends the update of its microcode, `intel-ucode.img` of `microcode-intel`, to the initramfs,
so the kernel loads it before anything else runs, loads the module of the kernel for its
virtualization, gives the kernel the parameters of its graphics, and provides the tools for its
graphics as programs of the hierarchy.
