# Machine check

`emulation.machine_check { configuration; scenario; }`: the checks of a machine flake,
built from its configuration alone, so a machine flake names its configuration and nothing of its
adapters. It yields `machine`, `firmware_refusal` where an adapter offers a refusal, and `window`
where the machine has a flash. Every check boots the installed machine the way the real machine
starts, through what its firmware platform starts, and tests everything in that boot: no check
starts a kernel directly, since no real machine takes that path. What every start probes is what the
adapters of the machine offer about themselves, as `probes/README.md` states. `scenario` adds what
a gate checks of its own configuration to the same starts: its `probes`, which run after the
offered ones, its `services`, every service of probes the configuration runs beside `machine_probe`
with its `name`, its `ledger` and its `records`, each the `invocation`, the `expectation` and the
`retry_bound` of one of its steps, its `error_reports`, its `error_commands` and its `report_tag`.
The report of every record of a service is a report the start must show, so no required report can
name a text no step reports, and `machine_probe` waits up to 900 seconds for the end of every
service, its `<ledger>.done`, before its own summary, so the machine never powers off while a
service still probes. The gate `machine` of CymenixOS is the check `machine` of its configuration
with its scenario.

`machine` starts an installer through its kernel, enrolls the test card of the emulation with the
passphrase `test-passphrase` and the firmware image an adapter offers, installs the machine onto
blank disks of 96 GiB with the serials of its disks, each on the controller of the bus its disk declares, AHCI for `sata`, NVMe, virtio or xHCI for `usb`, the disks of the pools of the partitions the
bootloader offers in the channel `boot_partitions` first, since the installer starts without
variables of UEFI and the firmware then tries the disks in their order, and starts it twice through what its firmware platform starts, its flash, UEFI, the BIOS
or the payload of Libreboot. The second start reaches the shell of rescue where an adapter
offers one. Every entry of `absences` of the scenario adds two starts: one without its
`absent_disks`, which shows its `reports` and its `success_report`, may show its `error_exemptions`
and has its `wait_seconds` more for its boot, and one with every disk again. An entry whose start
never reaches the system states its own `boot_report` and `console_inputs`. `firmware_refusal`
installs the machine without its preferences, applications, appearance, audio, display and probes,
since its start ends before the system starts, with the settings of the refusal an adapter offers,
and passes once the start reports that no key opens the disk. Every start prints the size each disk
image occupies on the host.
`window` is the program of `emulation.window` for the machine.

Every check changes only what QEMU cannot be, and names no adapter to do so:

- every flavor receives the guest drivers of QEMU and the service `machine_probe`, which runs the
  probes the machine offers and powers the machine off;
- every service waits up to 300 seconds for the services it depends on, instead of the bound its
  init declares, since the host of a check may be under a load a machine never meets;
- every menu of the bootloader waits no second;
- every adapter lays over its node the form it offers for an emulated machine in the channel
  `emulation`, as `emulated_form` reads it, or leaves its node out, such as a battery that QEMU
  does not have, and a start answers the passphrase at the prompts the adapters offer, reaches the
  shell of rescue through the inputs they offer on its second start, and refuses its key with the
  report they offer in the check `firmware_refusal`, which exists where an adapter offers a
  refusal;
- `secret_replacement` replaces every secret with a test value encrypted for a test identity,
  since no card leaves its owner;
- the window signs its flash with the test card, `test_card`, instead of the cards of the owner.

Every start of the machine ends within the bound of the gate once its activation reports
`cymenixos: activated`, the readiness of the machine itself, and its probes run within their own
bound of 1800 seconds after it, which exceeds the bound of every probe and of every wait for a
service, so the probe that never passed names itself before the start ends.

The starts fail on any line of their console that `console_error_reports` names, and every start,
the installer included, fails on an error of `cymenixos`.

`deploy_rehearsal` rehearses `cymenixos deploy` of the machine through `emulation.deploy_rehearsal`,
as `../deploy_rehearsal/README.md` states, for a machine whose firmware starts an EFI application;
every other start is an error of the evaluation. The new generation is the machine of `machine`
with the same probes, the old generation the machine of `old_configuration` of the
`deploy_rehearsal` of the scenario, the configuration itself by default, whose service of probes
runs nothing and rests. Both add the key of the deployer to the authorized keys of the account of
the endpoint of the unlocking, `root` where it names none, in every remote shell. The scenario
states the `memory` of the target, 4096 MiB by default, and the deployment reaches the target as
its host name in the domain of its discovery, `local` by default, and builds the attribute of that
host name.
