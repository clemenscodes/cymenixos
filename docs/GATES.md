# The gates

`nix flake check --print-build-logs` runs every gate, and only its exit code states whether the tree
is green. A single gate runs as `nix build --no-link --print-build-logs
.#checks.x86_64-linux.<gate>`. Every gate reads `src`, `docs` and `nix`, and the old
tree is exempt until it goes.

The repository is code alone: no build output, no disk image and no directory of scratch ever
lives in it, and a build runs only in the sandbox of `nix build`.

| Gate | What it refuses |
|---|---|
| `bios_installation` | the rehearsal of `emulation.installation` for a machine of BIOS, whose stick does not boot through the BIOS of QEMU, install the target onto a blank disk and report it present, or whose target does not then boot alone through the BIOS to the login prompt within 20 seconds |
| `bios_installation_image` | the image of the stick of real hardware of the machine of `bios_installation` that does not build |
| `clippy` | a lint of clippy in a crate, with every lint of `all` and `pedantic` denied |
| `comment` | a comment in a Nix file, a shell script or a file of Rust outside a directory `foreign_code` |
| `core` | a Nix file below `src/core` or `src/application` that names `pkgs`, `packages`, `nixpkgs` or `lib` |
| `deadnix` | a binding or an argument that no code reads |
| `evaluation` | a case whose outcome differs from its expectation, in every directory below `src` with a `tests/default.nix` outside a directory `tests` or `foreign_code`, which the gate finds itself |
| `format` | a Nix file that the formatter of the flake, nixfmt with a width of 80, would change |
| `flash_protection` | coreboot for the ThinkPad W541 whose configuration locks its flash without the setting `lock`, or does not lock it through the controller with that setting, or whose BIOS region is not that of its image of Libreboot, or a writer with a `protection` that keeps the BIOS of the saved image, or whose menu, kernel, initramfs or font of the rescue is empty or does not verify against its signature with `gpg --verify` |
| `libreboot_installation` | the rehearsal of `emulation.installation` for a machine of Libreboot, whose stick does not boot through the GRUB of its flash, install the target and report it present, or whose target does not then boot alone through that GRUB to the login prompt within 20 seconds |
| `libreboot_installation_image` | the image of the stick of real hardware of the machine of `libreboot_installation` that does not build |
| `line` | a line of a Nix file outside a directory `foreign_code` that is longer than 100 characters |
| `machine` | the one machine of every module, booted once in QEMU from its kernel and initramfs, whose probes do not all report within their bounds, or whose console shows an error |
| `nixos_paths` | nothing: it lists every package of the generation of `machine` that names `/run/current-system`, `/run/opengl-driver`, `/run/wrappers` or `/run/booted-system`, and their count |
| `readme` | a directory with a `default.nix` or a `Cargo.toml` and no `README.md` |
| `rust` | a test of a crate that fails, run by nextest while the executor of plans builds |
| `rustfmt` | a file of Rust that rustfmt would change |
| `systemd` | a store path in the closure of the generation of `machine` whose name contains `systemd`, or a package of that closure that brings units of systemd, a `*.service` below its `lib/systemd` or `etc/systemd` |
| `usb_installation` | the rehearsal of `emulation.installation` for a machine of UEFI, whose stick does not boot through OVMF from a USB stick, install the target onto a blank disk of NVMe and report it present, or whose target does not then boot alone through OVMF and GRUB to the login prompt within 20 seconds |
| `usb_installation_image` | the image of the stick of real hardware of the machine of `usb_installation` that does not build |
| `statix` | an antipattern statix finds in a Nix file |
| `word` | a word that is wrong in every technical text, in any file outside a directory `foreign_code` |
