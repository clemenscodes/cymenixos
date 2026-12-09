# One machine per firmware and per disk

A working note toward the decision of the owner of 2026-12-09 in `docs/ROADMAP.md`: the gates
start one virtual machine per firmware and one per disk, and everything that is software runs in
one single large check. Today 35 gates start a virtual machine of their own.

## The machines

| Machine | Started by | Former gates |
|---|---|---|
| firmware `uefi` | OVMF with its measurements and swtpm | `uefi_boot`, `tpm_sealing`, `remote_unlock`, `card_unlock`, `installation`, `copy_installation`, `boot_growth`, `kexec_deployment` |
| firmware `secure_uefi` | OVMF with the variables of Secure Boot | `secure_boot` |
| firmware `bios` | SeaBIOS | `bios_boot`, `mbr_boot` |
| firmware `coreboot` | the flash of coreboot | `flash_rescue`, `flash_signed_boot` |
| disk `nvme` | the controller of NVMe | `nvme_installation` |
| disk `usb` | a stick of USB | `memory_stick`, `usb_installation` |
| disk `optical_disc` | a drive of El Torito | `optical_boot` |
| disk `hybrid` | one disk with a BIOS boot partition and an EFI system partition | `hybrid_boot`, `grub_hybrid_boot` |
| software | firmware `uefi` and one disk of virtio | `session`, `seat`, `desktop`, `rescue_shell`, `remote_stream`, `transition`, `environment`, `boot`, `network_wake`, `preferences`, `consumer`, `storage_plan`, `storage_overwrite`, `storage_migration`, `storage_preservation`, `btrfs_root`, `zfs_installation` |

## The software check

Each former gate declares a machine of its own, with adapters that exclude each other, such as
seatd and elogind. The software check therefore starts one machine that walks through the former
gates in a fixed order, each a generation of its own: it switches to the generation of the next
former gate with `cymenixos switch`, or, where a former gate tests the start, with
`cymenixos boot` and a restart of the guest. A restart of the guest keeps QEMU, its disks and its
firmware. A direct start of the kernel would boot the generation QEMU names again after every
restart, so the software check starts through the firmware and GRUB of its disk, as a machine does.

## Steps

1. The emulation offers a gate that walks through a list of generations in one machine.
2. The software check replaces its former gates.
3. Each firmware and each disk gets its machine, and its former gates become its steps.
4. `docs/GATES.md` lists the new gates, and the former ones leave.
