# Linux

The adapter `linux` of the port `generation`. A generation is a directory with its plans and its
records. The plan `activation` runs while the machine starts: it mounts `/run`, lets
`cymenixos activate` link every configuration file, realize the accounts and mark the generation
as the current one, follows every step that runs once and every transition step, and hands off to
the first process of the service manager. The plan `switch` follows the transition steps alone,
after `cymenixos switch` has activated the generation. A contributed step follows the steps
`runtime` and `activation` it needs. The records are `configuration.json`, `accounts.json`,
`manifest.json`, which the platform states as settings, and `boot.json`, the boot entry with the
menu of the bootloader, whose parameters leave out `init`, since a record of a generation cannot
name the generation; `cymenixos boot` adds it. The images of the kernel and of the initramfs are beside them.
