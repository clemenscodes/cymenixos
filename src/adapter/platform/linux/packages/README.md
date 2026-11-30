# Packages

The packages of nixpkgs that the platform Linux builds anew for the Filesystem Hierarchy Standard,
as "Packages patched to the FHS" in `docs/ARCHITECTURE.md` states them. `linux-pam` calls
`unix_chkpwd` at `/usr/bin`, `polkit` reads its actions and rules below `/usr/share`, calls its
agent helper at `/usr/lib/polkit-1` and finds the session of a subject through elogind, since the
platform runs no logind of systemd, and `elogind` calls `halt`, `poweroff` and `reboot` at
`/usr/bin`, `sudo` calls its editor and `sendmail` at `/usr/bin`, `networkmanager` reads the
firmware below `/usr/lib/firmware` and calls the agent helper of polkit at `/usr/lib/polkit-1`, and `libvirt`
calls `qemu-bridge-helper` at `/usr/libexec`, `qemu-pr-helper` at `/usr/bin` and `libvirt_lxc` at
`/usr/libexec`, finds its emulators in `/usr/bin` and reads the modules of the kernel at
`/usr/lib/modules`. `discord` runs without the environment of bubblewrap that nixpkgs wraps around
it, whose paths are those of NixOS, and its wrapper names the drivers of Vulkan below
`/usr/share/vulkan/icd.d`, where the graphics of the hierarchy places them, and leaves the
libraries of the drivers to the `LD_LIBRARY_PATH` of the session, which names them in the store.
`glibc_loader` is the glibc whose loader reads `/etc/ld.so.cache`, the loader of `/lib64` for every
program built elsewhere. The platform hands these packages to its adapters in place of those of
nixpkgs.
