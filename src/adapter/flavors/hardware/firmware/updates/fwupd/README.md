# Fwupd

The adapter `fwupd` of the port `flavors.(flavor).hardware.firmware.updates`, with the fwupd of
its `package`, that of nixpkgs by default. It runs the daemon of fwupd as the service `fwupd` of
the init, gives the message bus its policy and the authorization its actions and rules, and its
programs, `fwupdmgr`, `fwupdtool` and `dbxtool`, appear below `/usr/bin`. The rules of the package
let a member of the group `wheel` in an active local session update the firmware of the internal
devices without a password, and every other action requests an administrator.

`/etc/fwupd` contains `fwupd.conf` with the mode `0640`, which the daemon demands and sets
itself on a file with any other mode, and the remotes of the package, the catalogs fwupd reads
below `remotes.d`: the Linux Vendor Firmware Service and the directories of the vendor of the
system. Where the `testing_release` of the catalog is true, the remote
`lvfs-testing.conf` of `foreign_code` replaces that of the package, which differs from it only in
that it is enabled. `/etc/pki/fwupd` and `/etc/pki/fwupd-metadata` contain the keys of the package
against which fwupd verifies the signatures of the firmware and of the catalog.

Every activation copies the installer of capsules of `fwupd-efi`, the program of UEFI that installs
a new firmware of the system at the next start, to `/run/fwupd-efi`, where fwupd looks for it, and
creates the state of the daemon below `/var/lib/fwupd` and its cache below `/var/cache/fwupd`
where they are absent.

Its realization in the channel `tasks` contains the task `firmware-catalog`, which refreshes the
catalog through `fwupdmgr refresh` at the `refresh` of the
catalog of the port. An account refreshes it at any time with `fwupdmgr refresh`, which
every active session may do, and `fwupdmgr update` installs the firmware it offers.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `services`, `bus`, `authorization`, `tasks` and `root` of
that interface, each a list of values in the structure of its channel.
