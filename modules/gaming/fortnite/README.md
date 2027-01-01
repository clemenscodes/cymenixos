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
- The kernel gets `iommu.passthrough=0` and `intel_iommu=on`. Easy Anti-Cheat demands both, on a processor of AMD, too.
- Every parameter of the kernel the machine declares survives, in front of those of the entry, as
  `kernel-parameters.nix` states. Two kinds do not: one the entry sets itself, and one of the virtual machines,
  which `droppedNames` lists. `iommu=pt` and `amd_iommu` are dropped because they would allow the passthrough that
  `iommu.passthrough=0` forbids, and `hugepagesz`, `transparent_hugepage`, `kvmfr.static_size_mb` and
  `vfio_iommu_type1.dma_entry_limit` because no virtual machine gets a device here.
- ZFS is the version of the signed modules `linux-cachyos-eac-zfs`, in the kernel and in its tools,
  as `storage.nix` states. The pool is imported as in the normal system.
- Wifi and Bluetooth of the MT7927 and `v4l2loopback` come from the kernel of CachyOS itself.
- CachyOS signs no module for OpenRazer, `kvmfr` and the capture card `sc0710`, so these are absent.
- `/lib64/ld-linux-x86-64.so.2` is the loader of glibc instead of `nix-ld`, for the programs of Epic.
- The service of Easy Anti-Cheat starts through its socket, with the units its installer would write.

## The entry of the desktop

`desktop-entry.nix` adds the entry `Fortnite`, which starts the game directly: it hands the address of the game to
the Epic Games Launcher, which starts first where it does not run. The entry names the class of the game's window,
so the taskbar shows the same icon.

The game grabs the keyboard, which would disable the shortcuts of Hyprland. A window rule disables that, so `Mod + Q`
closes the game.

## The settings of the game

The options follow the menus of the game: `video`, `game`, `mouse`, `binds`, `audio`, `interface`,
`accessibility`, `privacy` and `controller`. `settings-menus.nix` lists them with the name, the default and the
meaning of each. The menu for touch screens is absent, since it has no effect on a computer, and so are the
buttons and the look speed of a controller.

- `video`, `interface.language`, `audio.sound.quality`, `audio.sound.headphones` and `mouse.input.acceleration` belong
  to the machine and go into `GameUserSettings.ini`.
- `mouse.resolution` is the resolution of a Razer Viper V3 Pro in DPI, stored in the mouse. A rule of udev opens
  the mouse to the person at the screen.
- Everything else belongs to the account of Epic Games. The game loads its settings from the account at every start
  and replaces the file on the machine, so only a change of the account counts.

With `account.enable = true` the options become `~/.config/fortnite/settings.json`, and every switch runs
`settings apply` of `account.program`, which writes the settings of the machine while the game is closed. The settings of
the account need a sign-in: `fortnite settings apply --sign-in` opens the page of Epic Games, writes them and stores no
sign-in. So a setting changed in the game returns to the declared one. The settings stay writable in the game, a switch
never fails because of them, and the start of the machine leaves them alone. The module contains no such program: the configuration of the machine
passes one.

`account.client` names the client of the sign-in. Epic Games offers no public interface for these settings, so it can
change at any time.

`binds` names the first key of a command in Battle Royale, with the names of the game: `HotbarKeyF1` to
`HotbarKeyF5` are the wall, the floor, the stairs, the roof and the trap, `HotbarKey2` to `HotbarKey6` are the
weapons, `PerformBuildingEditInteraction` edits a building and `TogglePickAxe` takes the pickaxe.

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

Under Secure Boot GRUB starts only what its signed image lists: the image contains the
menu itself and the SHA-256 of every kernel, every initrd and every command line of it. A changed or unlisted
file is refused, a `grub.cfg` on the disk is never read, and the editor and the console of GRUB are closed.
While Secure Boot is off, nothing is refused.

## The signature

The firmware starts only signed programs while Secure Boot is on. `boot-installation.nix` builds the image of
GRUB with the menu and its list, and `signature.nix` signs this one file with the key in the slot 9c of a YubiKey,
`matcha` or `sequwitie`: one PIN and one touch for a switch, however many kernels the menu has. Every other card
is never asked. The same menu gives the same image, so a switch that changes nothing in the menu needs no card.

The new image replaces the old one only once it is signed. Where the owner closes the window of the PIN, the
switch ends with an error, and the old image with the old menu starts the older generations as before.

## Secure Boot

The database `db` of the firmware needs the certificates of `matcha` and `sequwitie` for GRUB, the certificate of
CachyOS for the kernel of Fortnite, and the digest of the driver in the ROM of every graphics card, without which a
card shows no picture before Linux. None is appended by hand. Until the keys
are enrolled, Secure Boot stays off, and Easy Anti-Cheat may refuse to run.

With `modules.gaming.fortnite.secureBoot.enable = true` the machine writes the keys itself at the first start in Setup
Mode, through the program in `menu/enrollment`. The owner does this once in the setup of the firmware of ASUS:

1. `Boot`, `Secure Boot`: `OS Type` to `Windows UEFI mode`
2. `Secure Boot Mode` to `Custom`
3. `Key Management`: `Clear Secure Boot Keys`, and confirm
4. `F10`, and confirm

The next start is the normal system. `key-enrollment.nix` writes the keys before the login, reads them back, selects
`BootED00` as the next start and restarts the machine once, so the firmware starts Fortnite with Secure Boot active. A
mark on the persisted disk, written before that restart, forbids a second one. Where a check refuses the keys or the
restart is forbidden, the machine goes on to the login, and the console and a notification on the desktop state the
reason. Outside of Setup Mode nothing happens. The firmware of ASUS states the end of Setup Mode only after that
restart, so the written keys count once they are read back equal. Where the next start still states Setup Mode, nothing
is written again, and the reason is shown.

Where the firmware starts nothing afterwards, `OS Type` set to `Other OS` and `F10` start the machine as before.
