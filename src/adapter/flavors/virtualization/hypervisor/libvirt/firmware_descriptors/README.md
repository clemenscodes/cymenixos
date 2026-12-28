# Firmware descriptors

The part `firmware_descriptors` of the adapter `libvirt`: the descriptions of the firmware of the
`emulator`, every file below `share/qemu/firmware` of its package, with every path of its images
in the store replaced by the same path below `/usr/share/qemu`. libvirt writes the path of the
firmware and of the template of its variables into the definition of a guest, so a guest names
`/usr/share/qemu/edk2-x86_64-code.fd`, which every generation retains, and never a path of the store
that a later collection removes.
