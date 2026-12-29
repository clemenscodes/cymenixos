# Packages

The packages of nixpkgs that the platform Linux builds anew for the Filesystem Hierarchy Standard,
as "Packages patched to the FHS" in `docs/ARCHITECTURE.md` states them. `linux-pam` calls
`unix_chkpwd` at `/usr/bin`, `polkit` reads its actions and rules below `/usr/share`, calls its
agent helper at `/usr/lib/polkit-1` and finds the session of a subject through elogind, since the
platform runs no logind of systemd, and `elogind` calls `halt`, `poweroff` and `reboot` at
`/usr/bin`, `sudo` calls its editor and `sendmail` at `/usr/bin`, `networkmanager` reads the
firmware below `/usr/lib/firmware` and calls the agent helper of polkit at `/usr/lib/polkit-1`, and
`libvirt` calls `qemu-bridge-helper` at `/usr/libexec`, `qemu-pr-helper` at `/usr/bin` and
`libvirt_lxc` at `/usr/libexec`, finds its emulators in `/usr/bin` and reads the modules of the
kernel at `/usr/lib/modules`. `linux` is built with `CONFIG_IMA_DISABLE_HTABLE`: the kernel of
nixpkgs has IMA without it, so the device mapper warns at its start that duplicate measurements of
IMA go unrecorded, while the platform loads no policy of IMA and IMA measures nothing. It is built
without `CONFIG_CFG80211_WEXT`, the wireless extensions over cfg80211, which no program of the
platform needs, since every one speaks nl80211, and whose use, such as by Chromium in Electron,
warns that it stops working. Its profiling of allocations starts off, without
`CONFIG_MEM_ALLOC_PROFILING_ENABLED_BY_DEFAULT`: the kernel of nixpkgs records the caller of every
allocation from its start, a tool of debugging that costs memory and time at every allocation and
warns that it failed to create the vector of a slab where an atomic allocation of its records fails
under the pressure of the cache of pages, while nothing of the platform reads those records. `sysctl
vm.mem_profiling=1` turns it on where an account debugs the memory of the kernel. Its patches in
`foreign_code` retain the log of the kernel free of warnings about what works:
`acpi-dsm-without-handle` lets `acpi_evaluate_dsm` answer nothing for a device without a node of
ACPI, as iwlwifi asks under a firmware without one, where it warned that the evaluation failed;
`btintel-reset-method-absence` reports a missing method `_PRR` of the Bluetooth of Intel at the
level debug, as it reports a missing node; `smt-warning-with-smt-control` warns about simultaneous
multithreading only when its control allows it and no rescan of the siblings runs, since under
`nosmt` x86 starts every sibling once and later brings the disabled siblings online once more, with
the control briefly on, so they settle in MWAIT, and the warnings of MDS and VMSCAPE appeared for
those moments, which never last; `ata-quirk-information` reports at the level info the quirks the
kernel applies to a drive and the link power management it turns off for a drive whose support is
broken, since the kernel handles both itself; `aspm-disable-without-control` warns that a driver
cannot disable ASPM on a link the firmware retains from the kernel only where the firmware left a
requested state on, since r8169 asks for it on every board whose FADT denies the kernel ASPM, such
as the MSI B460M of oro, whose firmware left ASPM off, and still receives `-EPERM`, so the driver
never takes over ASPM it does not control; and `blacklist-duplicate-hash` reports at the level debug
a hash the list of forbidden signatures of the firmware names twice, since the kernel forbids it
once all the same. `discord` runs without the environment of bubblewrap that nixpkgs wraps around
it, whose paths are those of NixOS, and its wrapper names the drivers of Vulkan below
`/usr/share/vulkan/icd.d`, where the graphics writes them in the root, and leaves the libraries
of the drivers to the `LD_LIBRARY_PATH` of the session, which names them in the store.
`glibc_loader` is the glibc whose loader reads `/etc/ld.so.cache`, the loader of `/lib64` for every
program built elsewhere. `vulkan_loader` is the loader of Vulkan that reads its configuration below
`/etc`, `/etc/vulkan` and `/etc/xdg/vulkan`, and the drivers below `/usr/share/vulkan`, where
nixpkgs compiles `/run/opengl-driver/share` into it, for a program that brings its loader along,
such as the wrapper of the Epic Games Launcher, under its own name, so no package of nixpkgs that
links the loader is built anew. `vendor_neutral_dispatch` is libglvnd, the dispatch of GL, under its
own name for the same reason, which reads the vendors of EGL below `/etc/glvnd/egl_vendor.d` and
`/usr/share/glvnd/egl_vendor.d` alone, where nixpkgs looks below `/run/opengl-driver/share` first,
and whose `libGLX` names no `/run/opengl-driver/lib` in its runtime path, so it finds the drivers of
GLX through the `LD_LIBRARY_PATH` of the session. `web_engine` is WebKitGTK 4.1, under its own name
as well, whose sandbox of bubblewrap binds the store alone, through
`foreign_code/webkit-store-sandbox.patch`, instead of the patch of nixpkgs that binds
`/run/current-system` and `/run/opengl-driver` beside it, since the sandbox binds `/usr` and `/etc`
of the root anyway. `mpv` names no `/run/opengl-driver/lib` in its runtime path, where nixpkgs
looks for CUDA, and `zsh`, `oh-my-zsh` and `neovim-unwrapped` rewrite every path of NixOS in their
text files after their installation, `/run/current-system/sw` to `/usr`, the modules of the kernel
to `/usr/lib/modules` and `/run/wrappers/bin` to `/usr/bin`, such as the completion of `modprobe`
and the plugins of `command-not-found` and autojump. The default path compiled into zsh comes from
glibc and stays until glibc is built anew. The drivers of video and compute are found at the paths
of the root, decided by the owner on 2026-12-10 although every package that links them is built
anew at every update of nixpkgs, since no cache offers them: `dri-pkgconfig-stub`, which tells
Xwayland and GStreamer where the drivers of DRI are, `libva` and `libva-minimal` look in
`/usr/lib/dri`, `libvdpau` in `/usr/lib/vdpau`, `libgbm` in `/usr/lib/gbm`, `ocl-icd` in `/etc/OpenCL/vendors` and `lilv`
in `/usr/lib/lv2`, each through the `driverLink` of `/usr` or the replaced path, `ffmpeg` and
`ffmpeg-headless` name no `/run/opengl-driver/lib` in their runtime path, and `openssh` calls
`passwd` at `/usr/bin/passwd`, its own path outside NixOS. glibc, dbus, kmod, linux-pam, util-linux
and at-spi2-core retain the paths of NixOS nixpkgs compiles into them, which reach nothing on a
machine of CymenixOS, since building them anew builds the whole system anew.
`foreign_code/grub-start-list.patch` adds the module `start_list` to a GRUB that has `grub-bootnext.patch`, for
an image with a signed list of what it starts, as the `README.md` of the core image of GRUB states.

`grub2_efi` gains the module `bootnext` of `foreign_code/grub-bootnext.patch`, whose command
`bootnext <number>` sets `BootNext` to the entry `Boot<number>` of the firmware, where it exists, and
restarts, since no command of GRUB writes that variable. Where the entry is absent or the firmware
refuses the variable, it prints one line `bootnext: ...` and fails as a test fails, which GRUB
neither prints as an error nor answers with a wait for a key, so the commands after it in the entry
run at once. Before it sets `BootNext`, it writes the number into `CymenixOSBootNext` of the vendor
`6c2f5d1e-8a3b-4c7d-9e2f-1a5b7c9d3e4f`, and where that variable still names the same entry at its
next run, the firmware did not start the entry: it removes the variable and fails the same way.
`grub2` and `grub2_efi` take `foreign_code/grub-fallback-entry-presence.patch`: where the entry
that GRUB started by itself fails, it tries the entries that `fallback` numbers, and it skips a
number past the last entry, which names no entry and which GRUB read without a check, and a
submenu, which starts nothing by itself and waits for a choice without end, so a menu whose entries
all fail reaches its last fallback, the entry `Restart`, instead of a wait. They also take
`foreign_code/grub-linear-volume-write.patch`: GRUB refused every write onto a volume of LVM, so
`save_env` could not spend `next_entry` on a machine whose `/boot` is a volume of LVM, and an entry
whose kernel never reaches its system started again at every start. A segment of one stripe maps
its sectors onto one physical volume in order, so the patch writes it as its read reads it, and
refuses a write onto any other segment, whose copies or parity it would leave stale.
`efifs` and `volume_driver` are packages of the platform of their own, not fixes of nixpkgs: the
drivers of UEFI of EfiFs and of the repository `volume-driver`, through which the firmware reads the
file system of the boot files and the volume of LVM below it, as their own READMEs state; `efifs`
takes `foreign_code/efifs-device-iterate.patch`, so its reader of ZFS finds every vdev of a pool.
`yubikey-touch-detector` gains the switch `YUBIKEY_TOUCH_DETECTOR_NOSSH` of
`foreign_code/touch-detector-ssh-watcher.patch`, which prevents it from moving the socket of the agent
of SSH aside for a proxy that fails once that agent restarts. `podman` links the
`libelogind` of the platform where nixpkgs gives it `libsystemd`, through an overridable copy that
takes the arguments podman passes to `libsystemd`, such as `withCompression`. `device_mapper_rules`
are the rules of eudev that `lvm2` ships for the devices of the device mapper, `10-dm.rules`,
`11-dm-lvm.rules`, `13-dm-disk.rules` and `95-dm-notify.rules`, without `69-dm-lvm.rules`, which
activates a volume group through `systemd-run` at `/run/current-system`, since the adapter `lvm`
activates its volume group in the initramfs. The platform hands these packages to its adapters in
location of those of nixpkgs.

elogind retains the state of its seats, sessions, users and inhibitors below `/run/elogind`, since
the platform has no `/run/systemd`: its build replaces every path below `/run/systemd` in its
sources, so the daemon, `pam_elogind` and `libelogind` agree on it. Every program the platform
runs that reads that state links this `libelogind`: polkit; `linux-pam`, whose `pam_limits` counts
the sessions of an account for `maxlogins`; `seatd`, whose `libseat` finds the session and the
seat of a compositor through elogind, with `aquamarine` for `hyprland` and `weston` built against
it, and `hyprland` built without `libsystemd` and with an `sdbus-cpp` on `libelogind` where its
version takes one, since `libsystemd` and `libelogind` export the same versioned symbols and the
first one a process loads answers every call of `libseat`; `wireplumber`, whose module `logind` follows whether the account is active on a seat; and
`networkmanager`, whose monitor of the sessions also looks for the seats below `/run/elogind`.
The `libsystemd` of nixpkgs reads the state below `/run/systemd` and finds none there. Every
other program of a generation that links it either reads no state of the sessions or falls back
the way it does without logind: `udisks` treats every drive as on the seat of its caller, while
polkit still decides on the active session; the `v4l2` plugin of pipewire watches its devices
through inotify; `obexd` of bluez stays active; `w` and `uptime` of procps read utmp; the daemon of
dbus uses its seats only for `at_console`, which no policy names; and agetty, `wall` and `write`
of util-linux read the sessions only once `/run/systemd/system` exists. `pam_elogind` contains
its own sd-login, but `pam_limits` runs in its host, and in a host that links `libsystemd`, such
as `sddm-helper` or `hyprlock`, a limit `maxlogins` counts no session until the packages are
built without systemd.

Xwayland compiles every keymap it receives without a warning of `xkbcomp`. Its patch of
`foreign_code/xwayland-keymap.patch` cuts the keymap of the compositor down to what X11 represents
before it compiles it, since a keymap of Wayland names keycodes up to 709 and maps virtual modifiers
such as `Hyper` onto bits beyond the eight real modifiers, which X11 cannot represent: it drops every
keycode above 255, sets the maximum to 255 and drops every mapping of a virtual modifier beyond
the real modifiers, which `xkbcomp` would clip and drop anyway. Its `xkbcomp`, built with the patch
of `foreign_code/xkbcomp-keysyms.patch`, resolves a keysym that libX11 does not know yet, such as
`XF86ElectronicPrivacyScreenOn` of xkeyboard-config, through libxkbcommon, which knows every keysym
of the kernel; that libxkbcommon runs no tests, since its tests start an X server that would need
this `xkbcomp`. Its xkeyboard-config is built with `foreign_code/xkeyboard-config-function-keys.patch`,
the fix of xkeyboard-config 2.49: `symbols/inet` of 2.48 maps `<I201>` and `<I202>`, which the
keycodes of evdev alias to `<FK23>` and `<FK24>`, a second time, to `F23` and `F24`, so `xkbcomp`
warned that the two keys are defined twice. Only Xwayland receives this `xkbcomp` and this
xkeyboard-config, so no other package builds anew.

`xdg-desktop-portal-hyprland` ends without destroying its manager a second time: once its loop
ends, as when its session bus restarts, it releases its objects of Wayland and disconnects from the
display itself, and upstream the destructor of its global manager then destroyed an output of
Wayland on that closed display at the exit of the process, which ended it with a segmentation
fault. The patch releases the manager after its loop, so the process ends with zero. Its end also
starts a shell that kills the process after five seconds should it still run, and that shell
reported a missing process after every regular end; it now kills only a process that still runs.

The platform applies these packages as an overlay to the whole set of packages of nixpkgs, so
every package that depends on one of them is built against it. In that overlay `systemd`,
`systemdMinimal` and `systemdLibs` are `absent-service-manager`, a package available on no
platform, and `udev` is eudev: every package whose switch for systemd asks
`lib.meta.availableOn` builds without it, and every package that takes systemd without such a
switch has a build of its own here, against eudev, against `libelogind` or without the feature,
as `docs/plans/SYSTEMD.md` lists. The `linux-pam` with `libelogind` is `login_pam` in the
overlay, which no package depends on, and reaches the adapters as `linux-pam`, since as the
`linux-pam` of the overlay it would depend on itself through elogind and libcap.

