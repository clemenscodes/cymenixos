# Deploy rehearsal

The gate `deploy_rehearsal`: `cymenixos deploy` of a machine of UEFI whose storage is the storage
of oro, as `emulation.deploy_rehearsal` rehearses it. Its system disk has an EFI system partition
and a group of LVM with a pool of ZFS for the boot files and an encrypted volume with a pool of
ZFS for the store, the persistence and the root, and its data disk an encrypted partition with a
pool of ZFS. Its unlocking needs the passphrase and a card, its endpoint is dropbear with its host
key in the TPM, and its console flavor runs NetworkManager, avahi, OpenSSH, sudo, pcscd and Nix.
NetworkManager has a wifi network with `cable_precedence` beside the wired one, so every start runs
the dispatcher program of the adapter, whose build runs its case.

The new generation contains `ballast`, 4 GiB in the store, so its closure exceeds the 3 GiB of
memory of the target and an installation that brings the closure through memory fails. The old
generation is the same machine without it. `passphrase.age` and `ssh_host_ed25519.age` are files of
age for an identity that no longer exists, since every secret of a check is replaced by a test value.
