# Intel

The adapter `intel` of the port `system.hardware.processor`: an Intel processor. In every flavor,
it prepends the update of its microcode, `intel-ucode.img` of `microcode-intel`, to the initramfs,
so the kernel loads it before anything else runs, and offers `kvm_intel`, the module of the kernel
for its virtualization, among the modules of `modules.demand`, which the device manager loads as
the processor announces its extensions for virtualization, so a processor without them, such as an
Intel processor whose firmware turned them off, still starts.

Its setting `graphics` states what the graphics of the processor offer beyond what the kernel does
by itself. Its `virtualization`, `omission` by default or `activation`, gives the kernel the
parameter `i915.enable_gvt=1`, which lets the graphics serve virtual machines, and its `tools`,
`omission` by default or `inclusion`, provides `intel-gpu-tools`, the tools for its graphics, as
programs of the hierarchy. A change of the setting costs a reboot, since the kernel reads its
parameters only at its start.
