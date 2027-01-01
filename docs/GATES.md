# The gates

A gate runs as `nix build --no-link --print-build-logs .#checks.x86_64-linux.<gate>`, and only its exit
code states whether it passes. A change passes with every gate whose derivation it changes, built side
by side, and with `evaluation`. The derivation of a gate is its `drvPath`, compared with the one of the
last commit: a gate with the same derivation reads nothing of the change, so it does not run.
`nix flake check` is not the gate, since it also starts every virtual machine the change does not reach.
Every gate reads `src`, `docs` and `nix`, and the old tree is exempt until it goes.

The repository is code alone: no build output, no disk image and no directory of scratch ever
lives in it, and a build runs only in the sandbox of `nix build`.

| Gate | What it refuses |
|---|---|
| `battery_charge` | the program that sets the charge of a ThinkPad, run against directories with the files of the kernel, that fails on a machine without a battery, succeeds before a battery in its slot is registered with its thresholds, or leaves a registered battery without the charge |
| `bios_installation` | the rehearsal of `emulation.installation` for a machine of BIOS, whose stick does not boot through the BIOS of QEMU, install the target onto a blank disk and report it present, or whose target does not then boot alone through the BIOS to the login prompt before a machine that sleeps or loops passes its bound of 20 seconds |
| `bios_installation_image` | the image of the stick of real hardware of the machine of `bios_installation` that does not build |
| `start_list` | an image of GRUB that, under Secure Boot in a virtual machine, starts a kernel, an initrd, a menu or parameters its signed list does not contain, refuses a listed one, or opens its editor or console |
| `silent_device` | OpenRGB, where a device that never answers stops its detection, is not reported, or delays the end of the program after SIGTERM |
| `key_enrollment` | the program that writes the keys of Secure Boot, where it writes one although `db` lacks the driver of a device, no key of `db` signed the loader or the firmware restores the keys of its vendor, or where the firmware does not start the signed loader afterwards, run in a virtual machine whose firmware demands a self-signed `PK` |
| `image_signature` | the program that signs programs of EFI with a card, where it asks a card with another key, spends more than one try on a wrong PIN, asks for a PIN twice, writes it to a file or leaves a process behind, run against simulated cards |
| `signature_race` | the program `gpg-signature` that, run against simulated agents of two machines, asks for a card anywhere but where it is plugged in, requests the insertion of an absent card nowhere, asks for a PIN before its card is plugged in or leaves a process behind |
| `card_insertion` | the program `gpg-signature` that, run with the real agent of GnuPG and a simulated card reader, shows another window than the request of GnuPG to insert the card, or a window for the PIN before the card is plugged in |
| `card_race` | the program `cymenixos` whose race of the cards, run against simulated cards of FIDO2 and PIV and another machine, differs from its cases: a card that answers second, is pulled out, is plugged in later or is not touched, a refused PIN, a cancelled request and a deadline that ends, or that asks for more than one PIN and one touch or leaves a process behind |
| `boot_file_repair` | a start that writes the environment block of GRUB without need or into a new file where the old one suffices, or that does not repair a FAT a loss of power damaged before it mounts it |
| `clippy` | a lint of clippy in a crate, with every lint of `all` and `pedantic` denied |
| `clock_synchronization` | a machine that does not restore a clock behind its last record before its services start, whose restored clock a relay of WireGuard refuses, whose tunnel closes once the clock is set back, or whose clocks a server of NTP does not set |
| `comment` | a comment in a Nix file, a shell script or a file of Rust outside a directory `foreign_code` |
| `core` | a Nix file below `src/core` or `src/application` that names `pkgs`, `packages`, `nixpkgs` or `lib` |
| `deadnix` | a binding or an argument that no code reads |
| `deploy_rehearsal` | the rehearsal of `cymenixos deploy` of a machine whose storage is the storage of oro, from a deployer to a target that runs its old generation in QEMU on one network of multicast, whose deployment does not start the system in memory, enroll both cards, install the new generation onto the disks, restart it and unlock it, whose start after the installation asks for more than the passphrase and one touch, shows other than one window of a card or asks for a PIN, whose target does not then pass its probes, or whose consoles show an error or the passphrase |
| `deployment_wait` | the program `cymenixos` whose deployment, run against a simulated host and a simulated clock, waits otherwise than its cases state: how often it asks the host, how long it pauses, what it reports meanwhile and which error ends the wait |
| `evaluation` | a case whose outcome differs from its expectation, in every directory below `src` with a `tests/default.nix` outside a directory `tests` or `foreign_code`, which the gate finds itself and checks in a derivation of its own, so a change rebuilds only the directories whose cases it changes |
| `explanation` | the generation of `machine` whose reference `cymenixos explain` cannot read, whole or for a node of it |
| `format` | a Nix file that the formatter of the flake, nixfmt with a width of 80, would change |
| `flash_measurement` | a measurement of the firmware that, on a real image of coreboot and in every shell that runs it, changes with the training of the memory, or does not change with one byte of any other region, or an unlocking whose creation leaves a slot no card opens, that removes a former image before the new one opens the volume, or that opens with an image nobody admitted |
| `flash_protection` | coreboot for the ThinkPad W541 whose configuration locks its flash without the setting `lock`, or does not lock it through the controller with that setting, or whose BIOS region is not the BIOS region of the descriptor of its image of Libreboot, or a writer with a `protection` that retains the BIOS of the saved image, or whose menu, kernel, initramfs or font of the rescue is empty or does not verify against its signature with `gpg --verify` |
| `hotel_login_disconnection` | a setup of Mullvad that undoes the lockdown mode or the disconnection a person set, so that the internet closes again after the login of a hotel |
| `hotel_login_window` | a machine in lockdown whose person cannot log in to the network of a hotel through a program outside the tunnel, or that opens anything else, starts without lockdown or does not connect after the login |
| `layer` | a crate that names the core of another family, or the core of its own family from outside its cores and its application, a core or an application that depends on a foreign crate or on an outer layer, a core without `#![no_std]`, and a crate without a layer in its path |
| `libreboot_installation` | the rehearsal of `emulation.installation` for a machine of Libreboot, whose stick does not boot through the GRUB of its flash, install the target and report it present, or whose target does not then boot alone through that GRUB to the login prompt before a machine that sleeps or loops passes its bound of 20 seconds |
| `libreboot_installation_image` | the image of the stick of real hardware of the machine of `libreboot_installation` that does not build |
| `line` | a line of a Nix file outside a directory `foreign_code` that is longer than 100 characters |
| `machine` | the one machine of every module, installed by `emulation.machine_check` onto a blank disk in QEMU and started through what its firmware starts, whose probes, those its adapters offer and those of its scenario, do not all report within their bounds in that start, or whose console shows an error |
| `memory_stick` | a stick of the system in memory that does not start through the GRUB of Libreboot after the key `s`, or without any key through a GRUB without UEFI that searches every device and through UEFI, or whose menu starts a kernel although the initramfs is unreadable |
| `minimal` | the machine of a bootloader, a kernel, an initramfs and the init `shell` alone, without any other port, that does not start in QEMU to the shell of its console and answer a command typed there |
| `nixos_paths` | nothing: it lists every package of the generation of `machine` that names `/run/current-system`, `/run/opengl-driver`, `/run/wrappers` or `/run/booted-system`, and their count |
| `readme` | a directory with a `default.nix` or a `Cargo.toml` and no `README.md` |
| `restart_delay` | a `finish` of a service of runit, of the init or of the account services, that, below a real `runsv`, restarts a service without the delay after an error or a crash, or delays one that ended with success, received the signal TERM or is stopped by `sv` |
| `rust` | a test of a crate that fails, run by nextest while the program `cymenixos` builds |
| `rustfmt` | a file of Rust that rustfmt would change |
| `absent_disk` | a machine that does not start without a disk only its data needs or from one disk of its mirror, hides that absence, writes below the mount point of an absent disk, starts a service whose paths are on it, loses data once the disk is back, or opens no rescue shell without the disks of its root |
| `step_necessity` | a program of invocations that ends at an error of an invocation the machine can go without, hides that error, or goes on after the error of any other |
| `systemd` | a store path in the closure of the generation of `machine` whose name contains `systemd`, or a package of that closure that brings units of systemd, a `*.service` below its `lib/systemd` or `etc/systemd` |
| `usb_installation` | the rehearsal of `emulation.installation` for a machine of UEFI, whose stick does not boot through OVMF from a USB stick, install the target onto a blank disk of NVMe and report it present, or whose target does not then boot alone through OVMF and GRUB to the login prompt before a machine that sleeps or loops passes its bound of 20 seconds |
| `usb_installation_image` | the image of the stick of real hardware of the machine of `usb_installation` that does not build |
| `statix` | an antipattern statix finds in a Nix file |
| `word` | a word that is wrong in every technical text, or an identifier with a word `docs/STYLE.md` refuses in identifiers, in any file outside a directory `foreign_code` |
| `fortnite_parameters` | an entry `fortnite` of the old tree that loses a parameter of the kernel the machine states, or retains one that the entry sets itself or drops by its name |
