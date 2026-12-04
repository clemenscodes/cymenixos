# Hybrid

The adapter `hybrid` of the port `system.storage.pools.(pool).firmware`: a pool whose disks both
the legacy BIOS and UEFI start. It adds what each needs, the BIOS boot partition of the adapter
`bios` and then the EFI system partition of the adapter `uefi`, so a bootloader that serves both,
such as limine, fills each and the disk starts on either firmware.
