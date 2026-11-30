# The gates

`nix flake check --print-build-logs` runs every gate, and only its exit code says whether the tree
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
| `desktop` | a machine of the platform Linux in QEMU with the base of a desktop and the preferences of alice on which, within 20 seconds from the start of QEMU, Hyprland does not run for alice with her panel, her login shell is not zsh, her home lacks the files of kitty, starship, neovim, yazi or mpv or one of them is not hers, her environment names no `EDITOR`, pipewire, wireplumber, mpd or gpg-agent does not run in her session, or the session of bob runs one of them |
| `evaluation` | a case whose outcome differs from its expectation, in every directory below `src` with a `tests/default.nix` outside a directory `tests` or `foreign_code`, which the gate finds itself |
| `format` | a Nix file that the formatter of the flake, nixfmt with a width of 80, would change |
| `line` | a line of a Nix file outside a directory `foreign_code` that is longer than 100 characters |
| `preferences` | a machine of the platform Linux in QEMU on which the preferences of alice do not place her file of kitty in her home, owned by her and with the socket her entry states over the one of the flavor, or on which, once alice and bob are logged in, the agent of keys of the roles of alice does not run in her session or has a service in the session of bob, within 20 seconds from the start of QEMU |
| `readme` | a directory with a `default.nix` or a `Cargo.toml` and no `README.md` |
| `rust` | a test of a crate that fails, run by nextest while the executor of plans builds |
| `rustfmt` | a file of Rust that rustfmt would change |
| `session` | a machine of the platform Linux in QEMU with elogind as its login on which greetd does not start Hyprland for alice, elogind does not know her session, polkit does not answer, the program of the action `suspension` the login states does not exist, the grants of alice, the graphics and the restart of the machine bound to her presence, do not take effect while polkit refuses her the power off, or `cymenixos rights alice` does not list both grants from the manifest of the flavor generation, within 20 seconds from the start of QEMU, or whose greetd reports an error |
| `transition` | a machine of the platform Linux in QEMU that does not switch to a second generation with `cymenixos switch` and back with `cymenixos roll-back` each boot within 20 seconds from the start of QEMU, whose file hierarchy runs no program built elsewhere through `/lib64/ld-linux-x86-64.so.2` and no script of `/bin/bash`, or whose switch does not replace a managed file root edited and remove a link the second generation no longer states |
| `statix` | an antipattern statix finds in a Nix file |
| `word` | a word that is wrong in every technical text, in any file outside a directory `foreign_code` |
