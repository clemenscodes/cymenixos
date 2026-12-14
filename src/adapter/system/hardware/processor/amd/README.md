# AMD

The adapter `amd` of the port `system.hardware.processor`: an AMD processor. It offers its
realization in the channel `early` of the interface linux. In every flavor, the initramfs prepends
the update of its microcode, `amd-ucode.img` of `microcode-amd`, so the kernel loads it before
anything else runs, and offers `kvm_amd`, the module of the kernel for its virtualization, among the
modules of `modules.demand`, which the device manager loads as the processor announces its
extensions for virtualization, so a processor without them, such as an AMD processor whose firmware
turned them off, still starts.
