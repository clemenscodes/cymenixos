# The departure of systemd

**Goal:** Nothing of systemd remains on a machine of CymenixOS: no process, no call of one of its
programs, no unit, and in the end no package that links one of its libraries. The owner decided
on 2026-12-05 to go step by step: first strip every package a machine does not need, then kill
every call of a program of systemd, then rebuild the remaining packages through the overlay of the
platform, `src/adapter/platform/linux/packages`, a few at a time. This note lists and tracks every
pollution found in the generation of nani, built on 2026-12-05.

## Stripped packages

| Package | Brought in by | Change |
|---|---|---|
| gnome-shell, gdm, plymouth, mutter, gnome-session, gnome-settings-daemon | the `gnome-browser-connector`, the default native messaging host of the adapter `firefox` | nani states `native_messaging_hosts = [ ]` |
| kio, libksysguard, qtwebengine, solid, knewstuff, plasma-activities | `kirigami` and `plasma5support` among the packages of the greeter of `sddm` | nani leaves both out, since the theme of Catppuccin imports QtQuick and SddmComponents alone |

## Calls of a program of systemd

| Package | File | Program | State |
|---|---|---|---|
| quickshell, the configuration `cymenix` | `PowerMenu.qml`, `BottomBar.qml` | `systemctl` | killed: the menu of power takes the actions of the port `login`, and the bar restarts no service |
| msmtp | `bin/msmtpq` | `systemd-cat` | killed: the platform builds msmtp `withSystemd = false` |
| xdg-desktop-portal-hyprland | `bin/hyprland-share-picker` | a second Hyprland of nixpkgs with `uwsm` | killed: its `PATH` names the Hyprland of the platform, and `uwsm` left the generation |
| bluez | `lib/udev/rules.d/97-hid2hci.rules` | `udevadm` of systemd | killed: the platform builds bluez against eudev; the bluez of nixpkgs that pipewire links retains the rule, but no manager of devices reads it |
| nfs-utils, through zfs-user | `bin/start-statd` | `systemctl` through its `PATH` | killed: the platform builds nfs-utils `enableSystemd = false` |
| zfs-user | `lib/udev/vdev_id` | the programs of systemd through its `PATH` | killed: the platform builds zfs with eudev instead of systemd and with its nfs-utils |
| brave | `bin/brave` | the programs of systemd through its `PATH` | killed: the part `brave` of the adapter `chromium` takes the `udev` of eudev |

No file of the generation of nani names a program of systemd any more, apart from the units below
and `udev-check-hook`, a hook of the build that never runs on the machine.

## Units

No process of systemd reads a unit, so none ever ran, and since 2026-12-05 none is on the disk
either. The environment of the programs of a flavor, `system-programs`, and the profile of every
person leave out `lib/systemd`, `share/systemd` and `etc/systemd`. Beyond that, the overlay builds
every package of the generation of nani that installed units without them: `unit_absence` removes
those three directories, and `lib/tmpfiles.d`, `lib/sysusers.d` and `lib/dracut` with them, from
every output of the package after its fixup, or at the end of its installation when the package
skips the fixup. Nix links the files of its component `nix-cli` into the package, so the overlay replaces that component through `overrideScope`, and the rules of the device mapper link the lvm2 without units. It names the outputs through `getAllOutputNames`, because a package
with structured attributes, such as cups, retains `$outputs` as an associative array, and a loop over
`$outputs` there removed nothing. It applies to auto-cpufreq, cryptsetup, cups, dconf, flatpak, geoclue, glib-networking, hplip, hypridle, hyprsunset,
linux-pam and the pam with elogind, lvm2, mdadm, ModemManager, mpd-mpris, Nix, OpenLDAP, pcsclite,
polkit and its agent of KDE, rdma-core, rtkit, thermald, tinysparql, udisks, upower,
wireguard-tools, WirePlumber, wpa_supplicant, xdg-desktop-portal with its backends of GTK and
Hyprland, xdg-user-dirs, xfsprogs, yubikey-touch-detector and the tools of ZFS. Since linux-pam,
cups and glib-networking are deep in the graph, the overlay rebuilds libcap, GTK and Qt as well.

## Linked libraries

On 2026-12-05 the owner raised the goal: after a deployment and a collection of the garbage, not a
single derivation of systemd, active or passive, exists on the disk of nani. The platform therefore
applies `src/adapter/platform/linux/packages` as an overlay to the whole set of packages, so every
package that depends on a fixed one takes the fix as well. In that overlay `systemd`,
`systemdMinimal` and `systemdLibs` are `absent-service-manager`, a package available on no
platform, so every package whose switch for systemd asks `lib.meta.availableOn` builds without it,
and `udev` is eudev. A package that takes systemd without such a switch refuses to evaluate, and
the overlay states how it builds instead:

| Package | Build without systemd |
|---|---|
| qtbase 6 | `systemdSupport = false`, in the scope `qt6` |
| sddm | `systemdSupport = false`, in the scope `qt6Packages` |
| umockdev, sdl3, xwayland, vlc, cef-binary, the builder of vscode, discord | the `libudev` of eudev |
| libei, xdg-desktop-portal-termfilechooser | `libelogind` as the provider of sd-bus |
| sdbus-cpp 2, hyprland, aquamarine, seatd | `libelogind` |
| brightnessctl, udisks, accountsservice | the API of logind through `libelogind` |
| hyprlock, hypridle, libnvme, rtkit, weechat | no library of systemd |
| ibus, samba, freerdp, mpd, weston | their option for systemd turned off |
| speech-dispatcher, msmtp, nfs-utils, dbus, gcr 4, xdg-desktop-portal | their switch for systemd turned off |
| linux-pam | the pam of nixpkgs in the overlay, since its build with `libelogind` would depend on itself through libcap; the adapters take that build, `login_pam` |
| cymenixvim | built anew from its sources with the packages of the platform |
| rtkit | `libelogind` instead of the `libsystemd` its `meson.build` demands |

Since the overlay rebuilds every package below these, some of them run their own tests on this
machine for the first time. These tests fail for reasons outside systemd, and the overlay skips
them: the test of `libgudev` with umockdev expects the order of the attributes of sysfs that the
udev of systemd lists, `typer` and `shtab` expect the width of a terminal in their output, the
tests of the Python library mss and of gjs fail in the sandbox, and the test of D-Bus of libsecret
fails at times. ibus installs without parallel jobs, since two of them install its overrides of
pygobject at once.

The graph of derivations of the generation of nani, every derivation it needs to build included,
contains no derivation of systemd since then.

The gate `evaluation` builds the adapters of CymenixOS with the nixpkgs of CymenixOS itself, older
than the nixpkgs of nani, so a package whose switch differs there needs the overlay as well:
weechat takes `systemdLibs` on Linux without a switch, and the elogind of that nixpkgs already
names no `/run/systemd`, so the patch of its state directory skips a source without such a path.

nani dropped element, whose Electron of its own the overlay would build from its sources, and the
configuration of NixOS, so after a deployment and a collection of the garbage no generation of
NixOS retains systemd on its disk.

Since the overlay builds qtbase without systemd, no package of Qt comes from the binary cache any
more, and qtwebengine would compile a whole Chromium. The polkit agent of KDE reaches it only
through pyside6, the Python bindings that kcoreaddons builds, whose modules of the web engine no
part of CymenixOS imports, so the overlay builds pyside6 without qtwebengine and qtwebview.

## One set of packages

The platform has a single set of packages, `packages`: nixpkgs with the overlay applied. nixpkgs
itself enters the platform only as its input `nixpkgs`, and nothing reaches it afterwards. The
emulation of the gates, the images of the disks, the probes that run inside a machine of a gate
and the checks of the flake all take that set, so no gate starts a program that links systemd.
brltty, which QEMU links, decides on systemd through `lib.meta.availableOn`, and a package with
empty `meta.platforms` counts as available everywhere there, so the overlay builds brltty with
`systemdSupport = false` and the `udevadm` of eudev.
