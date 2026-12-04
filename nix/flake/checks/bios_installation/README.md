# The gate of BIOS

The rehearsal of `machine_run.installation` for a machine whose firmware is a BIOS: the board `pc`
with the disk of the target on a controller of AHCI of its own and the stick behind a controller
of xHCI, booted by the BIOS of QEMU. The pool of the target has the firmware `bios`, which adds
its BIOS boot partition, and the stick and the target state `grub_bios`; the target brings the
adapter `bios_board` of `system.hardware.model` in its own `src`. The gate types
`/run/installation/modules`, `/run/installation/install --overwrite cymenixos-target` and
`/run/installation/plan`, and the target must then boot alone through the BIOS to its login
prompt. `bios_installation_image` builds the stick of real hardware for the same machine.
