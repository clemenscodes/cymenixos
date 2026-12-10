# The gates

`nix flake check --print-build-logs` runs every gate, and only its exit code states whether the tree
is green. A single gate runs as `nix build --no-link --print-build-logs
.#checks.x86_64-linux.<gate>`. Every gate reads `src`, `docs` and `nix`, and the old
tree is exempt until it goes.

The repository is code alone: no build output, no disk image and no directory of scratch ever
lives in it, and a build runs only in the sandbox of `nix build`.

| Gate | What it refuses |
|---|---|
| `bios_installation_image` | the image of the stick of real hardware of the machine of `bios_installation` that does not build |
| `clippy` | a lint of clippy in a crate, with every lint of `all` and `pedantic` denied |
| `comment` | a comment in a Nix file, a shell script or a file of Rust outside a directory `foreign_code` |
| `core` | a Nix file below `src/core` or `src/application` that names `pkgs`, `packages`, `nixpkgs` or `lib` |
| `deadnix` | a binding or an argument that no code reads |
| `evaluation` | a case whose outcome differs from its expectation, in every directory below `src` with a `tests/default.nix` outside a directory `tests` or `foreign_code`, which the gate finds itself |
| `format` | a Nix file that the formatter of the flake, nixfmt with a width of 80, would change |
| `flash_protection` | coreboot for the ThinkPad W541 whose configuration locks its flash without the setting `lock`, or does not lock it through the controller with that setting, or whose BIOS region is not that of its image of Libreboot, or a writer with a `protection` that keeps the BIOS of the saved image |
| `libreboot_installation_image` | the image of the stick of real hardware of the machine of `libreboot_installation` that does not build |
| `line` | a line of a Nix file outside a directory `foreign_code` that is longer than 100 characters |
| `nixos_paths` | nothing: it lists every package of the generation of `machine` that names `/run/current-system`, `/run/opengl-driver`, `/run/wrappers` or `/run/booted-system`, and their count |
| `readme` | a directory with a `default.nix` or a `Cargo.toml` and no `README.md` |
| `rust` | a test of a crate that fails, run by nextest while the executor of plans builds |
| `rustfmt` | a file of Rust that rustfmt would change |
| `usb_installation_image` | the image of the stick of real hardware of the machine of `usb_installation` that does not build |
| `statix` | an antipattern statix finds in a Nix file |
| `word` | a word that is wrong in every technical text, in any file outside a directory `foreign_code` |
| `zfs_installation_1`, `zfs_installation_3`, `zfs_installation_1_encrypted`, `zfs_installation_3_encrypted` | an installer in QEMU whose `cymenixos install` of a target of UEFI onto one disk, or onto three disks with `raidz1`, the variants `encrypted` with the pool on a volume of LUKS on every copy of its partition that one typed passphrase opens, with `/boot` on a volume of LVM and a pool of ZFS with the datasets `root` of the lifetime `start`, `nix` and `persist`, or `cymenixos install --plan` after it, does not end with 0 within 300 seconds after the start of the installer, or whose target does not boot alone through OVMF twice within 20 seconds each, writing `/persist/marker` and `/marker` the first time and finding the first and not the second the next, with the vdev of its layout in the pool |
