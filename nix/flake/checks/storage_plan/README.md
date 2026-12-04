# Storage plan

Boots the installer of the gate `installation` twice with the disk of the target beside its own. The
first boot installs the target as that gate does. The second opens the vault of the target with its
passphrase and fails unless `cymenixos install --plan` reports every layer present and ends with the
status 0, and unless `cymenixos install` refuses the disk, once the first partition has another
identifier than the configuration states, with the status 5 and without a change, each within 20
seconds from the start of QEMU and its probes within 60 seconds more.
