# The gates

`nix flake check --print-build-logs` runs every gate, and only its exit code states whether the tree
is green. A single gate runs as `nix build --no-link --print-build-logs
.#checks.x86_64-linux.<gate>`. Every gate reads `src`, `docs` and `nix`, and the old
tree is exempt until it goes.

The repository is code alone: no build output, no disk image and no directory of scratch ever
lives in it, and a build runs only in the sandbox of `nix build`.

| Gate | What it refuses |
|---|---|
| `bios_boot` | a machine with the firmware `bios` and the bootloader `grub_bios`, which the BIOS of QEMU starts from the boot sector and the core image the disk image writes, and whose console does not show the login prompt within 20 seconds from the start of QEMU |
| `boot` | a machine of the platform Linux that shows no login prompt on its serial console in QEMU within 20 seconds from the start of QEMU, through the payload of GRUB of Libreboot, the menu of every flavor and the disk with its partition table |
| `btrfs_root` | a machine whose root is btrfs with the subvolume `home`, as the disk image writes it, and whose console in QEMU does not report within 20 seconds from the start of QEMU that the root is btrfs and `/home` the subvolume `home` |
| `clippy` | a lint of clippy in a crate, with every lint of `all` and `pedantic` denied |
| `comment` | a comment in a Nix file, a shell script or a file of Rust outside a directory `foreign_code` |
| `consumer` | a machine whose own `src/adapter` brings the port `flavors.(flavor).banner` and its adapter `console` beside the tree of CymenixOS, and whose console in QEMU does not show the banner within 20 seconds from the start of QEMU |
| `core` | a Nix file below `src/core` or `src/application` that names `pkgs`, `packages`, `nixpkgs` or `lib` |
| `deadnix` | a binding or an argument that no code reads |
| `desktop` | a machine of the platform Linux in QEMU with the base of a desktop and the preferences of alice on which, within 20 seconds from the start of QEMU, Hyprland does not run for alice with her panel, her login shell is not zsh, her home lacks the files of kitty, starship, neovim, yazi or mpv or one of them is not hers, her environment names no `EDITOR`, pipewire, wireplumber, mpd or gpg-agent does not run in her session, no thread of her pipewire runs with the realtime scheduling `SCHED_FIFO` or `SCHED_RR` through her grant `realtime_scheduling.use`, the session of bob runs one of them, polkit allows bob, who has no such grant, the realtime scheduling, `fc-list` does not list a font another program of the generation placed below `/usr/share/fonts` or scans a font for it, or Sunshine does not run as its service account with the variables of the sessions of the machine, an encoder of H.264 and `PULSE_SERVER` naming the sound socket of alice, which that account cannot open |
| `environment` | a machine of the platform Linux in QEMU on which alice, logged in without privilege and granted `package_store.use`, does not switch her home with `cymenixos home switch` to a generation she builds from a configuration of her account, which changes her file of kitty and adds the variable `RIPGREP_CONFIG_PATH` and the service of her agent of keys, does not see all three in a new session, or does not see the home of the machine again, without the agent, in a new session after `cymenixos home roll-back`, within 20 seconds from the start of QEMU |
| `evaluation` | a case whose outcome differs from its expectation, in every directory below `src` with a `tests/default.nix` outside a directory `tests` or `foreign_code`, which the gate finds itself, and in `nix/flake/machine_run` |
| `format` | a Nix file that the formatter of the flake, nixfmt with a width of 80, would change |
| `line` | a line of a Nix file outside a directory `foreign_code` that is longer than 100 characters |
| `optical_boot` | a machine whose disks have the adapter `optical_image`, booted in QEMU from its ISO as a CD-ROM through the BIOS of QEMU and GRUB, whose root is not the overlay of its squashfs below a layer in memory or whose console does not show the login prompt within 20 seconds from the start of QEMU |
| `preferences` | a machine of the platform Linux in QEMU on which the preferences of alice do not place her file of kitty in her home, owned by her and with the socket her entry states over the one of the flavor, or on which, once alice and bob are logged in, the agent of keys of the roles of alice does not run in her session or has a service in the session of bob, within 20 seconds from the start of QEMU |
| `readme` | a directory with a `default.nix` or a `Cargo.toml` and no `README.md` |
| `remote_stream` | a machine of the platform Linux in QEMU with the base of a desktop, Sunshine as its remote desktop and Hyprland for alice, in which, within 20 seconds from the start of QEMU, Sunshine does not name the sound socket of alice in `PULSE_SERVER` or serve its interface, Moonlight inside the machine does not pair with it through a PIN its probe sets through the interface of Sunshine, or the log of Sunshine does not show that the stream Moonlight starts opened its video and its audio from the sound server of alice and ended once Moonlight ended it |
| `rust` | a test of a crate that fails, run by nextest while the executor of plans builds |
| `rustfmt` | a file of Rust that rustfmt would change |
| `seat` | a machine of the platform Linux in QEMU whose flavor has agetty as its login, seatd as its seat and no elogind, on which Hyprland does not run for alice through greetd, or seatd does not keep the device of the graphics of her session open, within 20 seconds from the start of QEMU, or whose greetd reports an error |
| `session` | a machine of the platform Linux in QEMU with elogind as its login on which greetd does not start Hyprland for alice, elogind does not know her session or keeps its state elsewhere than below `/run/elogind`, `/run/systemd` exists, polkit does not respond, the program of the action `suspension` the login states does not exist, the grants of alice, the graphics and the restart of the machine bound to her presence, do not take effect while polkit refuses her the power off, or `cymenixos rights alice` does not list both grants from the manifest of the flavor generation, within 20 seconds from the start of QEMU, or whose greetd reports an error |
| `transition` | a machine of the platform Linux in QEMU that does not switch to a second generation with `cymenixos switch` and back with `cymenixos roll-back` each boot within 20 seconds from the start of QEMU, whose file hierarchy runs no program built elsewhere through `/lib64/ld-linux-x86-64.so.2` and no script of `/bin/bash`, or whose switch does not replace a managed file root edited and remove a link the second generation no longer states |
| `statix` | an antipattern statix finds in a Nix file |
| `word` | a word that is wrong in every technical text, in any file outside a directory `foreign_code` |
