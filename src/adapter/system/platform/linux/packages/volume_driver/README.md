# Volume driver

The driver of UEFI of the repository `volume-driver` of the owner, built from `source`, which shows
every linear logical volume of LVM2 to the firmware as a block device, so the firmware reads the file
system on such a volume through its own drivers or those of EfiFs. Its image is
`lib/volume-driver/volume_driver_x64.efi`, an EFI boot service driver.

The build follows the one of the repository without importing a file of it, since the flake admits
no import from a derivation. The rustc of nixpkgs ships the standard library for the host alone, so
Cargo builds `core`, `alloc` and `compiler_builtins` for the target `x86_64-unknown-uefi` itself with
`-Zbuild-std` and the feature `compiler-builtins-mem`, admitted by `RUSTC_BOOTSTRAP=1`, from the
source of the standard library of the same compiler, `rustPlatform.rustLibSrc`, which
`__CARGO_TESTS_ONLY_SRC_ROOT` names. The crates of its `Cargo.lock` come vendored as a derivation of
fixed output with its own hash, and the build joins them with the crates that the source of the
standard library vendors, in a directory that its configuration of Cargo puts in place of crates.io,
so the build needs no network. `lld-link` of LLVM links the image with
`/subsystem:efi_boot_service_driver`.

`source` is an argument, so `volume_driver.override { source = ...; }` builds another commit or a
local checkout, such as a path of the clone; where its `Cargo.lock` differs, the hash of the vendored
crates changes with it.
