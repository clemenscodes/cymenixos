# CachyOS EAC

The adapter `cachyos_eac` of the port `flavors.(flavor).startup.kernel`: the kernel of CachyOS for
Easy Anti-Cheat Linux v2, `linux-cachyos-eac`, as CachyOS built and signed it, never built or signed
anew, since EAC trusts a kernel only by the signature of the CachyOS EAC CA. Its part `package`
fetches the package of the kernel from the mirror of CachyOS as a derivation of fixed output, copies
its `vmlinuz` as the image and its modules as the tree of modules, and indexes them with `depmod`. A
contributor that names a set of modules of nixpkgs by its `path` in its `modules.sets`, such as
`zfs_2_4` of the
storage of ZFS, receives the package of CachyOS signed for this kernel instead,
`linux-cachyos-eac-zfs`, since a module built outside of CachyOS never loads beside its signature; a
set CachyOS signs no package for ends the evaluation with an error. Its parameters start with
`lockdown=integrity`, `iommu.passthrough=0`, `lsm=landlock,lockdown,yama,integrity,bpf`,
`module.sig_enforce=1` and `sysctl.kernel.kexec_load_disabled=1`, which the CachyOS wiki names for
EAC and `eac-status` reads on the command line, followed by the `parameters` of its port and of
every contributor, and `loglevel=7`, since CachyOS builds its kernel with the console level 4, which
shows warnings alone, while the kernel of nixpkgs shows every message, so the console of a start
looks the same with either kernel. Its contribution to the hierarchy is that of
`platform.kernel_configuration`. The firmware verifies the image against its database of Secure Boot
when GRUB loads it, so the machine enrolls the CachyOS EAC CA there.