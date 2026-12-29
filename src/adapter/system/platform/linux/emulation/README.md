# Emulation

The part `emulation` of the platform Linux: the start of a machine of the platform in QEMU,
which the flake offers as
`lib.x86_64-linux.emulation`, so the flake of a machine boots its own configuration in a check of
its own, with what it must change for QEMU stated in that check. It is built from the packages of
nixpkgs as the flake receives them, not from those the platform fixes, since QEMU and its tools
run on the host of the build. It writes the disks of a machine through `writing` of the part
`disk_image` of the platform, and `installation`, in `installation`, is the stick, its image and the rehearsal of the first
installation of any machine on real hardware. `gate` takes the disks of the machine from the interface of its
port
`system.storage.disks`: it runs their writer in the build directory of the gate with the
generation of the machine and the size of 1 GiB and names no paths of the store, so the image of
the root has the boot files and the menu of the bootloader but no store, and attaches every disk
the interface names by its file and its serial, a fixed disk on virtio and an optical disc as a
CD-ROM on the controller of IDE. It boots the machine through GRUB as the payload of Libreboot,
with the modules `part_gpt`, `lvm`, `ext2` and `btrfs`, which searches `/boot/grub/grub.cfg` as
the GRUB in the flash does and retains its own menu and modules under `/payload` of its CD-ROM, so
the search never finds the payload itself before a menu on a volume of LVM, the last devices GRUB
searches, as its `boot_source` `payload` states by default, from the disk through the BIOS of QEMU with `disk`, from the optical disc through the
BIOS of QEMU with `optical_disc`, from the disk through UEFI with OVMF with `uefi`, or directly
with the kernel and the initramfs of its default flavor with `kernel`, and attaches the closure
of the generation to the machine as an image of EROFS on virtio with the label `store`, through
the share `store_share`, which the initramfs mounts at `/nix/store`. The board has no drive of
floppy disks, as no machine of CymenixOS has one, so the search for the label of the store never
reads an empty drive. No image of a disk ever reaches
the store, and a machine with errors, its disks among them, ends the evaluation with their
descriptions. It reads the serial console twenty times a second, looks for
errors in its finished lines alone, since an exemption may match the end of a line, and ends the machine at once, on
the first report of an invocation that ended with an error status, a panic or an oops of the kernel (`BUG:`, `Oops:`, a general
protection fault) or a check in error, which it looks for before success, so an error in the same
reading as the last report still fails, on the report of success once the console states every
report of `prerequisite_reports` as well, or at its bound of
20 seconds from the start of QEMU, which `progress_bound` ends only for a machine that sleeps or
loops, and shows the reports of the console and, on an error, the
lines around the first one.

A gate that tests the start of a real machine states how its machine differs from that default.
`boot_payload` is the image of the GRUB the BIOS of QEMU starts with `payload`, such as the payload
of the Libreboot of that machine. `firmware_image` is the image of a firmware QEMU runs instead of
its BIOS with the `boot_source` `firmware`, such as coreboot with the payloads of a machine.
`board` is the board QEMU emulates, `pc` by default or `q35`, the chipset ICH9 that coreboot
supports. `disk_bus` attaches every fixed disk on `virtio` by default or on a controller of AHCI,
as a laptop with SATA has it: with `ahci`, the board `pc` gains a controller of its own, and the
board `q35` attaches the disk to the controller of its chipset. With `usb`, every fixed disk is a
USB stick behind a controller of xHCI, as an installer starts from a stick on a real machine. With the
`boot_source` `disk`, the disks of the machine boot first, in their order, as the owner chooses the
stick in the boot menu of a real BIOS, and a blank disk never comes before them.
With the `boot_source` `secure_uefi`, QEMU starts OVMF built with Secure Boot, its code read only
and the store of its variables from `firmware_variables`, of the gate or of a single boot, in a
snapshot, so every boot starts from the same keys and a gate states the keys of Secure Boot as a
file of variables. With the `boot_source` `persistent_uefi`, QEMU starts OVMF with its code read
only and the store of its variables in `uefi_variables.fd` of the build directory, a copy of the
empty store of OVMF that every boot of the gate with that source shares, and a reset of the machine
restarts it in situ instead of ending QEMU, so an entry of the firmware that one boot writes, such
as the `Boot####` of a generation, and a `BootNext` that GRUB sets before its reset take effect in
the boots after it, as on a real machine. With `trusted_platform_module`, every boot of the gate has a TPM 2.0 of
`swtpm` behind `tpm-tis`, whose state lives in the build directory across all boots of the gate,
and the `uefi` start is an OVMF built with its measurements, so a gate seals and unseals across
starts.
The gate writes its disks and its store image in its own build directory, never in a derivation of
their own, so nothing of a run remains in the store but the output of the gate, and a run of the
gates never fills the disk of the host with images that no later run reads.
`disk_size` is the size of the image. Without it, the image is sized from the closure, twice as
large plus 8 GiB, so it has room for the store and for the copy of every package below `/usr/lib`
that the activation writes, whether the store is on the disk or in its image, and never more
than it needs. The gate
states the size before the writer starts, such as `boot: writing disk (1G)`, and the writer
reports each of its phases, such as `disk-writer: partition encrypted (251s)`, so a long write is
never silent. `store_supply` is `image` by default, the closure of the generation and of
`closure_roots` as that image, `store.erofs` in the build directory of the gate, compressed with lz4, so the machine reads its store from a block device of its own and from the
cache of its kernel, as a machine reads its disk. The image contains the empty directory `.links`
that every store of Nix has, so Nix reads the closure of the generation from it without writing; a gate whose machine writes to its store, such
as `environment`, states the setting `writes` `memory` of its share. No gate shares the store of
the build over 9P: every request over 9P waits for the main thread of QEMU, and a start makes
hundreds of thousands of them, so a host busy with other builds slowed a start over 9P fourfold
where it slows a start from the image by a fifth. `closure`,
with which the writer writes the whole closure of the generation into the store of the root, so
the machine starts from its disk alone, and `closure_roots` names further paths of the store
whose closure the store of the root contains beside the generation, none by default.
`disk_passphrase` is a passphrase the writer adds to the
unlocking of the root as a slot of its own, none by default. `root_preparation` is a program
the writer runs with the tree of the root once that tree is complete and before the writer
formats it, none by default, such as a check that leaves the disk as another system left it
before the switch to CymenixOS. `disk_preparation` is a program the gate runs with the file of
every fixed disk once the writer wrote them and before the first boot, none by default, such as
the installation of the bootloader of that other system, which needs the file systems of the disk
itself. `console_inputs` lists inputs, each a
`prompt` and a `text`: once the console states the prompt, the gate types the text and Enter
on the serial console, a character every 20 milliseconds, as the owner types a passphrase into
GRUB or presses Enter in its menu, and reports when it typed it; the inputs follow one another in
their order. An input with `concealment` set, such as a passphrase, must never appear on the
console: a boot whose serial log contains its text fails, even where every report arrived, since a
console that echoes it shows a prompt that turned the echo off or no prompt at all, as when the
output of the start blocks the prompt of the unlock. `subsequent_boots` lists the boots that follow the first on the same disk, none by
default, each with its own `console_inputs`, `prerequisite_reports`, `success_report`, `error_reports`, which add to the `error_reports` of the gate for that boot alone, and `error_exemptions`, the patterns of lines that match an error report and still fail nothing, each of which the gate that states it must explain, beside the one exemption of every boot, the report `cymenixos: package N of M written: <name>`, whose name of a package, such as `perl5.42.3-Test-Fatal`, is no error, as a
machine restarts after an invocation of its own; every boot starts QEMU anew, has its own bound of 20
seconds from that start for its boot, which ends with its `boot_report` where it names one, such
as the line that shows the desktop runs, and with its `success_report` otherwise; the probes after
a `boot_report` have the seconds of its `probe_bound_seconds` more, 60 by default, retains its own
serial console in `serial.log` and moves the console of the boot before it aside, starts through
its own `boot_source`, the one of the gate by default, so one disk starts through the BIOS and
then through UEFI, and attaches the disks its `attachment` names: `every_disk` by default, the
disks the writer wrote, the store of the build and every blank disk, `blank_disks`, the blank disks alone, or, where the boot states `absent_disks`, the disks the writer
wrote and the store without the disks of those roles, and with `absent_blank_disks` the blank disks
without those roles, so a boot starts a disk an
earlier boot installed without anything else. `blank_disks` of the gate lists those disks, none by
default, each with its `role`, its `serial` and its `size`: the gate creates every one as an empty
file `<role>.raw` of that size before the first boot and attaches it as a fixed disk with its
serial, as an installer finds a new disk of a real machine. A blank disk may name its
`controller`, `nvme` for a controller of NVMe, `virtio` or `ahci` as `disk_bus` by default, which
the gate adds where `disk_bus` names another, and its
`sector_size`, 512 bytes by default and 4096 for a disk of native 4K sectors, its `slot`, the
address of its device on the bus of PCI, such as `0x10`, so the disk retains the location a firmware
names in its entries across boots that attach other disks beside it, as a disk of a real machine
does, its `boot_index`, the location of the disk in the order in which the firmware tries the
devices, so the firmware starts it before the network, and its `image`, a
raw image the disk starts with instead of emptiness, such as a disk of data that an install must
retain. A boot may state its `ending`: `cut` by default, where the gate ends QEMU once the boot
reported its success, as a plug pulled, or `power_off`, where the program of its probes ends with
`power_off_invocation`, `poweroff` of the machine, and the gate waits, with a
`progress_bound` of 20 seconds after the success, for the machine to power off on its own, through
the last stage of its init, which
unmounts every file system, and fails the boot with `no power off` where QEMU still runs, so a
boot that a later boot of the same disk follows leaves no file system unclean behind. The first
boot takes the `probe_bound_seconds` of the gate. The gate reports the time of every boot, such as `nani: boot 2 ready after 9.4s (limit 20s),
probes done after 16.7s`, and on an error its outcome, such as `error: boot: boot 1 timed out after
20.0s (limit 20s)`. Every line of the gate starts with its `report_tag`, the name of the gate in
lower case, and every report of a probe in the machine with `probe:`; a check in the machine that
reports `error: probe:` ends the boot with an error. Once QEMU ends, the gate
writes `console.txt`, the console without carriage returns, colors and empty lines, and prints
from it, so the console a failure shows is readable in any terminal.

`system` and `console_flavor` are the configuration every gate starts from, with the disk
`system` and its serial, the firmware `libreboot` and the processor `amd`, since QEMU hands the
machine the processor of its host, the root on the partition `root` of the pool `system`, whose
file system is ext4, and the adapter `image` of its disks; its console flavor has the stack of
authentication `linux_pam`, which its login on the serial console needs. `report_invocation`, `rest_invocation`,
and `power_off_invocation` yield the invocation that reports a text on the console, the invocation
that rests for good and the invocation that powers the machine off, for the programs of the probes
of the gates, which run their invocations in the order of the list. A report runs `report_program`, whose script is `report_script`: it opens `/dev/console`
anew for every attempt and tries up to 40 times, 50 milliseconds apart, since agetty hangs up the
serial console when it starts on `ttyS0`, and a write to a descriptor of the console opened before
that hangup, such as the output a service inherits, ends with an error of input and output. The
cases in `tests` state both.
`retried_invocation` yields the invocation it receives, repeated every 250 milliseconds for up to
300 seconds until it succeeds, `account_process_probe` the invocation that finds a program by
its exact name among the processes of an account, and `login_program` a program service of the adapter `shell`
that waits until elogind lists its sessions, and then logs an account
in on a terminal through agetty. `session_output_commands` yields the commands a gate runs on an
error: they cut the root partition out of the image of the disk, or take the whole image where the
disk has no table of partitions, check it, and show the end of the
file of the session of alice on it. `machine_outcome` yields the outcome of the assembly of a
machine, its interfaces among it, or ends the evaluation with the descriptions of its errors.
Where the interface of the disks names an `early_archive`, the archive of the early files of the
first start that the writer left beside the disk, such as the key file of an encrypted root, a
start with the `kernel` hands the kernel that archive and the initramfs as one initial ramdisk,
the archive first, as GRUB hands both to the kernel.

`window` starts a machine in a window of QEMU on the host, to look at and use by hand, from the same
disks the gate writes, and updates it the way a real machine is updated. It takes the name of its
program, the machine, its `firmware_image` and its `remote_shell`, the `account` that receives the
new generation over SSH, the `port` of the host that QEMU forwards to port 22 of the machine, and
the `authorized_keys_file`, the path in the root of the disk where the window writes its key, such
as a file below a persisted home that the server of SSH of the machine reads. Optionally it takes
its `memory`, `board`, `disk_bus`, `disk_passphrase`, the `passphrase_prompt` of the bootloader,
`Enter passphrase for` by default, its `boot_signing`, and its `display_arguments`, a virtio GPU
with OpenGL in a window of GTK by default, or `-display none` for a start without a window. The
`boot_signing` is a program that signs the boot files below a root it receives, none by default,
for a machine whose flash loads only signed files: the window runs it with the root of the disk it
writes, and after every `cymenixos switch` or `cymenixos boot` on the machine itself, as root with
`/`, once it has copied the program into the store of the machine.

The program takes a directory and retains there the disk, a key of SSH that it generates once,
`access_key`, the generation the disk contains and the fingerprint
of its storage. The fingerprint is `storage_fingerprint` of the manifest of the machine: a hash of
the settings of `system.storage` itself, its `pools`, `disks` and `unlocking`, and of
`system.hardware.disks`, so the partition layout, the encryption, the subpools, the file systems
of the root and the disks change it, while the swap, the persistence, the shares and every flavor
do not. Where no disk is there yet or the fingerprint differs, the program writes the disk of the
closure with the phases of the writer on the terminal. The writer then registers the closure in
the database of Nix of the root, as `nix-store --load-db` does with its registration, so the store
of the machine knows which paths it contains, and writes the public key at the
`authorized_keys_file`. The disk has room for twice the closure and 1 GiB beside it, since the
writer of btrfs, `mkfs.btrfs --rootdir`, needs about 1.9 times the size of the closure for its
data and its metadata and grows an image that is smaller: for the closure of nani of 26.6 GB it
grew an image of 35.2 GB, the closure and 8 GiB, to 49.7 GB. Twice the closure is therefore the
least the disk can be, and the 8 GiB a gate adds beside it are 1 GiB here: for nani the disk is
54.4 GB instead of 61.9 GB, and once written, its store occupies about 27 GB and leaves about 25
GB to the generations that follow, so only a change that replaces most of the closure, such as a
new revision of nixpkgs, writes the disk anew.

The program then starts QEMU with a tablet of USB as the pointer, sound through PipeWire, a
network of the user on slot 3 beside the display on slot 2 that forwards the `port` of the
loopback address of the host to the server of SSH of the machine, and the serial console on a
socket whose log it shows on the terminal. Whenever the console shows the `passphrase_prompt`, the
program types the `disk_passphrase` and Enter on that socket, so a start and every restart of the
machine unlock its disk without the owner. Where the disk contains another generation than the one of
the program, the program waits up to 300 seconds until the machine accepts its key over SSH, asks
the machine through `sudo nix-store --check-validity --print-invalid` which paths of the closure it
lacks, and compares their size with the free space of its store. Where they fit with 2 GiB to
spare, it copies them with `nix copy --no-check-sigs --to ssh-ng://` and the remote program `sudo
nix-daemon`, whose daemon trusts root and so takes the paths the host built without a signature, and
which copies exactly the paths the machine lacks. It then runs `sudo cymenixos switch` with the generation,
and, where the switch refuses since the change costs more than an activation, `sudo cymenixos
boot` and `sudo reboot`. It waits until `/run/cymenixos/current_generation` of the machine is the default
flavor of the new generation, records the generation and hands the window to the owner. Where the
paths do not fit, it ends QEMU, writes the disk anew and starts it again. An error of the
deployment leaves the machine running its generation and the record as it was, so the next start
deploys again. SSH accepts any host key of the machine, since the forward reaches the machine of
the window alone, on the loopback address, and a machine whose root is renewed at every start may
present a new host key at every start. The machine needs a server of SSH that reads the `authorized_keys_file` for the
`account`, `sudo` without a password for it, and the daemon of Nix.
The program reports each step with its name and the seconds since the start of QEMU, the
generation by the first 12 characters of its hash, such as `nani-machine: copying 6 paths, 2.3 MiB
(24.0 GiB free)` and `nani-machine: switched to p9wcz1dih7jw (23s)`.

A boot may state `host_inputs`, each with a `prompt` and a `command`: once the console states the
prompt, the gate runs the command with bash on its own side, in the background, in the order of
the list, such as `ssh` through a port QEMU forwards into the machine, so a gate unlocks a machine
from afar as its owner does. `openssh` is among the programs of every gate. A command that fails fails the gate at once, and one that fails after the machine reported
success fails it once the machine ends.

`test_pinentry` is a function of a passphrase that yields the pinentry of a gate, which answers
every request of a PIN with that passphrase, so a probe that enrolls a card in a machine without an
agent of GnuPG gives `cymenixos enroll` its passphrase through `PINENTRY_PROGRAM`.

`installation_flavor` is the flavor of the system that installs a machine in the check of a
machine flake, as `installation_flavor/README.md` states, and `console_error_reports` the patterns
of the console that fail such a check, every report of an error, a failure, a refused permission,
a missing program or file, a warning and a fault of the kernel, so every machine flake checks its
console against the same list.

`machine_emulator` is the QEMU of every gate and of the window, built without `io_uring`. With it,
the main loop of QEMU 11.1.2 waits through `io_uring`, and in part of the starts the firmware then
stops at the first bytes of its console, whether the console is a socket or a file, and goes on
only much later or once a client connects. In 90 starts of the firmware with `io_uring` 33 stopped
so for 20 seconds, and in 90 without it, mixed with them on the same host, none did. A report to
QEMU states the same of the commands of the TPM, since version 10.2.0:
<https://gitlab.com/qemu-project/qemu/-/work_items/4581>.

`card_emulator` is that QEMU with the emulated FIDO2 card of canokey, `-device canokey`,
whose `file` retains the store of the card. Its library is built with
`foreign_code/canokey-store-mount.patch`: a card whose file does not exist yet formats its store
before it mounts it, instead of mounting the empty file first and reporting a corrupted directory,
and a card whose file exists mounts its store or fails, instead of formatting a store that does not
mount and so wiping the card without a word.

`deploy_rehearsal` is the rehearsal of `cymenixos deploy` from a deployer to a target, two machines in QEMU
on one network of multicast, as `deploy_rehearsal/README.md` states.

`machine_check` builds every check of a machine flake from its configuration, as
`machine_check/README.md` states, so a machine flake names its configuration and the few probe
settings only it knows, and `secret_replacement` replaces every secret of a configuration with a
test value, as `secret_replacement/README.md` states. The platform hands the emulation its
`machine_value`, the assembly of a machine from a configuration, with `realization_offers`, the
structures of its `channels` and its `paths`, so both read a machine as the platform assembles it.

`probe_step { ledger; invocation; expectation; retry_bound; }` runs one probe without stopping the
service around it: it repeats the invocation every 250 milliseconds within `retry_bound`
milliseconds, `probe_retry_bound` by default, 300 seconds, and once where it is 0, retains the
output of every try to itself, and reports `probe: <expectation>` with the uptime once the probe passes, or prints the
output of the last try and `error: probe: <expectation> failed` and appends the expectation to the
file `ledger`. `probe_summary ledger` then reports the count of the failures as an error, or
`probe: every probe of <subject> passed`, `probe_success_report ledger`, which names the subject of
`/run/<subject>-probe-failures` so a gate never takes the summary of one service for that of
another, and marks the end of its service with the file `<ledger>.done`, which
`probe_completion ledger` tests, so the service that powers the machine off waits for every other
service of probes before its own summary. Every service of probes of the gates is a sequence of
such steps with its summary at its end, so a start reports every failure at once.
