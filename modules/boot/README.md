# Boot

- `v4l2loopback` ships index files such as `modules.alias` that collide with those of the kernel when
  NixOS joins the modules. The join generates them again, so the package drops them.
- The GRUB of Libreboot is in the flash and only reads `grub.cfg`, so `devices` is `nodev` and nothing
  is installed to the disk. `grub-install` fails there, because the disk has no BIOS boot partition.
- That GRUB cannot give Linux a VGA text mode. With `text`, the default of NixOS, the screen remains
  empty until i915 starts, so Linux uses the graphics mode that GRUB has set.
- It contains its font and `gfxterm`, and `vbe` does not exist there. The `insmod` lines of the
  generated menu would only print errors, so they are removed.
