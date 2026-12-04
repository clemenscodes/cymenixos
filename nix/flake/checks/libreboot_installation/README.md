# The gate of Libreboot

The rehearsal of `machine_run.installation` for a machine of Libreboot, whose GRUB in the flash
reads only `grub.cfg`: the board `q35` with the chipset ICH9 that Libreboot supports, the disk of
the target on its controller of AHCI, the stick behind a controller of xHCI, and the GRUB of the
payload in place of the flash. The stick and the target state `grub_libreboot`, and the target
brings the adapter `libreboot_board` of `system.hardware.model` in its own `src`. The gate types
`/run/installation/modules`, `/run/installation/install --overwrite cymenixos-target` and
`/run/installation/plan`, and the target must then boot alone through the payload to its login
prompt. `libreboot_installation_image` builds the stick of real hardware for the same machine.
