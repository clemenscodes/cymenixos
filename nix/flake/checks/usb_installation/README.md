# The gate of USB

The rehearsal of `emulation.installation` for a machine of UEFI: the stick boots in QEMU through
OVMF from a USB stick behind a controller of xHCI, and the disk of the target hangs on a controller
of NVMe. The pool of the target declares its EFI system partition of 300 MiB at `/efi` with its
type, which `grub_efi` names, and its root of ext4 with the UUID by which GRUB finds the boot
files. The stick and the target bring the adapter `usb_board` of
`system.hardware.model` in
their own `src`, as a real machine brings the adapter of its model with the modules its storage
and its keyboard need early, and the flavor is the flavor of real hardware, with `linux_pam` as
its stack of authentication, since `login` needs the service of the login. The gate types
`/run/installation/modules`, `/run/installation/install --overwrite cymenixos-target`,
`/run/installation/storage_report` and `/run/installation/boot_entry`; the boot entry `cymenixos` must
appear, and the target must then boot alone through OVMF to its login prompt. Without `atkbd` in
the model, `modules` names it as missing and nothing is written. `usb_installation_image` builds
the stick of real hardware for the same machine.
