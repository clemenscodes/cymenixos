# Fortnite

A specialisation of NixOS that starts Fortnite with Easy Anti-Cheat Linux v2:
`modules.gaming.fortnite.enable = true`. The normal system changes only in its GRUB, which the
card signs, and in the persisted login of the Epic Games Launcher.

## What differs in the specialisation

- The kernel is `linux-cachyos-eac`, as CachyOS built and signed it, because Easy Anti-Cheat trusts
  a kernel by its signature. It loads only modules with a signature of CachyOS.
- `module-certificates.nix` adds empty files for the certificates of the modules, which nixpkgs reads
  from every kernel. The signature of CachyOS needs none of them.
- The driver of NVIDIA has the version of the signed modules `linux-cachyos-eac-nvidia-open`. The
  versions in `kernel.nix`, `graphics.nix`, `storage.nix` and the package of the kernel change
  together.
- ZFS is the version of the signed modules `linux-cachyos-eac-zfs`, in the kernel and in its tools,
  as `storage.nix` states. The pool is imported as in the normal system.
- Wifi and Bluetooth of the MT7927 and `v4l2loopback` come from the kernel of CachyOS itself.
- CachyOS signs no module for OpenRazer, `kvmfr` and the capture card `sc0710`, so these are absent.
- `/lib64/ld-linux-x86-64.so.2` is the loader of glibc instead of `nix-ld`, for the programs of Epic.
- The service of Easy Anti-Cheat starts through its socket, with the units its installer would write.

## The start

The menu of GRUB has the entry `NixOS - Fortnite`. Easy Anti-Cheat refuses a kernel that GRUB started,
so the entry runs `bootnext ED00`: GRUB sets `BootNext` and restarts, and the firmware starts the kernel
itself, once. The start after it shows the menu again, whose default remains the normal system. Where
the firmware has no `BootED00` or did not start it at the last attempt, the entry starts the same system
through GRUB, without Easy Anti-Cheat. `fortnite-start-confirmation` removes the variable with which GRUB
recognizes such an attempt.

Only the entry of the newest generation starts through the firmware. The entries of older generations
start through GRUB.

`boot-installation.nix` runs whenever NixOS writes its menu. It copies the kernel, the initrd and the
certificates to `EFI/fortnite` on the EFI partition, signs, installs `EFI/BOOT/BOOTX64.EFI` and writes
`BootED00`. `loader.nix` is that GRUB, with every module in its image, since GRUB loads no module from a
disk under Secure Boot. The entry of the firmware must start `EFI/BOOT/BOOTX64.EFI`.

Before the first of these installations replaces `EFI/BOOT/BOOTX64.EFI`, it copies the GRUB found there to
`EFI/fortnite/previous.efi`. The entry `NixOS without Secure Boot` of the firmware, `BootED01`, starts that
copy and is the last in the order. It has no signature, so it starts only while Secure Boot is off.

Without shim, GRUB refuses every kernel under Secure Boot, because no verifier answers for it.
`grub-firmware-verification.patch` adds a verifier that hands every kernel to `LoadImage` of the firmware,
which checks its signature against `db`, so GRUB starts a signed kernel and refuses any other.

## The signature

The firmware starts only signed programs while Secure Boot is on. `signature.nix` signs GRUB and every
kernel of the menu with the key in the slot 9c of a YubiKey, `matcha` or `sequwitie`, and asks for its PIN
in a window. It passes over a program that is signed already, so a switch without a new kernel or GRUB
asks for nothing. A switch without the card ends with an error before the system changes, and the older
generations still start.

## Secure Boot

1. Have the recovery key of BitLocker at hand if Windows is on the machine: a change of Secure Boot
   can make Windows ask for it.
2. In the setup of the firmware, append `matcha_db.cer`, `sequwitie_db.cer` and `cachyos_eac_ca.cer` of
   `EFI/fortnite` to the signature database `db`. Append them and delete no key, so Windows and the
   graphics cards start as before.
3. Turn Secure Boot on. It remains on for the normal system, Windows and Fortnite.
