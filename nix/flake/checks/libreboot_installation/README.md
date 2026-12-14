# The gate of Libreboot

The rehearsal of `emulation.installation` for a machine of Libreboot, whose GRUB in the flash
reads only `grub.cfg`: the board `q35` with the chipset ICH9 that Libreboot supports, the disk of
the target on its controller of AHCI, the stick behind a controller of xHCI, and the GRUB of the
payload in place of the flash. The stick and the target state `grub_libreboot`, and the target
brings the adapter `libreboot_board` of `system.hardware.model` in its own `src`. The gate types
`/run/installation/modules`, `/run/installation/install --overwrite cymenixos-target`,
`/run/installation/storage_report` and `/run/installation/next_entry`, and the target must then boot alone
through the payload to its login prompt. Its disk has the layout of a machine of Libreboot without
an EFI system partition: `/boot` is ext4 on the volume `boot` of the group of LVM `boot` in the
first partition, and the root ext4 in the second. `next_entry` names the entry `default` in the
`grubenv` of that volume, so GRUB must write the empty `next_entry` onto the volume of LVM before
it starts the entry, and the boot fails where GRUB reports `diskfilter writes`. `libreboot_installation_image` builds the stick of real hardware for the same machine.
