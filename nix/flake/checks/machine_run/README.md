# Machine run

The run of a machine of the platform Linux in QEMU that the gates `bios_boot`, `boot`,
`btrfs_root`, `consumer`, `desktop`, `preferences`, `session` and `transition` share. `gate` takes the disks of the machine
from the interface of its port `system.storage.disks`: it runs their writer in the build directory
of the gate with the generation of the machine and the size of 1 GiB and names no paths of the
store, so the image of the root has the boot files and the menu of the bootloader but no store,
and attaches every disk the interface names by its file and its serial. It boots the machine
through GRUB as the payload of Libreboot, with the modules `part_gpt`, `ext2` and `btrfs`, as its
`boot_source` `payload` states by default, from the disk through the BIOS of QEMU with `disk`, or
directly with the kernel and the initramfs of its default flavor with `kernel`, and shares the
store of the build with the machine over 9P, through the share `store_share`, which the initramfs
mounts at `/nix/store`. No image of a disk ever reaches the store, and a machine with errors, its
disks among them, ends the evaluation with their descriptions. It reads the serial console twenty
times a second and ends the machine at once, on the report of success, on the first report of a
step in error, a panic of the kernel or a check in error, or at its bound of 20 seconds from the
start of QEMU, and shows the reports of the console and, on an error, the lines around the first
one.

`system` and `console_flavor` are the configuration every gate starts from, with the disk
`system` and its serial, the firmware `libreboot` and the processor `amd`, since QEMU hands the
machine the processor of its host, the root on the partition `root` of the pool `system`, whose
file system is ext4, and the adapter `image` of its disks. `report_invocation`, `rest_invocation`
and `successor_step` yield the invocation that reports a text on the console, the invocation that
rests for good, and a step that follows the steps it names, for the plans of the probes of the
gates. `retried_step` yields a step that follows the steps it names and is retried every 250
milliseconds for up to 15 seconds, `account_process_probe` the invocation that finds a program by
its exact name among the processes of an account, and `login_program` a program service that
waits until elogind lists its sessions and the socket of turnstile exists, and then logs an account
in on a terminal through agetty. `session_output_commands` yields the commands a gate runs on an
error: they cut the root partition out of the image of the disk, check it, and show the end of the
file of the session of alice on it. `machine_outcome` yields the outcome of the assembly of a
machine, its interfaces among it, or ends the evaluation with the descriptions of its errors.
