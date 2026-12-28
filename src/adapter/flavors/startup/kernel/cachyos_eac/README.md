# CachyOS EAC

The adapter `cachyos_eac` of the port `flavors.(flavor).startup.kernel`: the kernel of CachyOS for
Easy Anti-Cheat Linux v2, `linux-cachyos-eac`, as CachyOS built and signed it, never built or signed
anew, since EAC trusts a kernel only by the signature of the CachyOS EAC CA. Its part `package`
fetches the package of the kernel from the archive of CachyOS as a derivation of fixed output,
copies its `vmlinuz` as the image and its modules as the tree of modules, and indexes them with
`depmod`.
A provider of the channel `drivers` that names a set of modules of nixpkgs by its `path` in its
`modules.sets`, such as `zfs_2_4` of the storage of ZFS, receives the package of CachyOS signed for
this kernel instead, `linux-cachyos-eac-zfs`, since a module built outside of CachyOS never loads beside its signature; a
set CachyOS signs no package for ends the evaluation with an error.

Its parameters start with `printk.devkmsg=on`, as those of the adapter `linux` do, since the
programs of the start of a machine write their output to `/dev/kmsg`. Its setting `parameters`
follows, empty by default, then `lockdown=integrity`, `iommu.passthrough=0`,
`lsm=landlock,lockdown,yama,integrity,bpf`, `module.sig_enforce=1` and
`sysctl.kernel.kexec_load_disabled=1`, which the CachyOS wiki names for EAC and `eac-status` reads
on the command line, and last the `parameters` of its port and of every provider. CachyOS builds
its kernel with the console level 4, which shows warnings alone, while the kernel of nixpkgs shows
every message, so a machine that wants the console of a start to look the same with either kernel
states `loglevel=7` in the setting `parameters` of this adapter.

Its setting `modules` states the modules of Linux in the structure `modules` of
`cymenixos.linux.structures.kernel`, as the adapter `linux` does, so a switch between the two retains
them.

It offers its realization in the channels `root`, `boot` and `kernel` of the interface linux, the
last with the tree of its modules for the initramfs. Its value in
the channel `root` is that of `platform.kernel_configuration` with its setting `modules`, and where the port states
`firmware_entry`, its value in the channel `boot` names its flavor among the `firmware_entries` of
the bootloader. The firmware verifies
the image against its database of Secure Boot when GRUB loads it, so the machine enrolls the
CachyOS EAC CA there.

It reads the parameters and the modules that the selected adapters offer in the channel `drivers`
of the interface `linux`.
