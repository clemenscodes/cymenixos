# Boot

The boot files of Linux. `files` states where every adapter of the port `system.startup.bootloader`
for Linux retains the kernels, the initramfs images and the menu of every generation, as its setting
`files`, so no port knows a path: the `directory` of the boot files, `/boot/cymenixos` by default,
and the `mount_point` of the file system that contains them, `/` by default. A switch between two
bootloaders of Linux retains them, since every one states the same structure.
