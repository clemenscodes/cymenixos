# Endpoint

The port `system.storage.unlocking.endpoint`: the early remote shell of the unlock, an option of a
machine whose owner unlocks it from afar. It states no keys of its own: the machine states them
once, in the `authorized_keys` of the remote shell of its flavors, `flavors.(flavor).network.remote.shell`,
whose interface yields them, and its setting `account` names the account whose keys log in to the
initramfs, such as keys of the type `sk-ssh-ed25519` on the cards of the owner, or, where it names
none, the default, the keys of every account of every remote shell. Its other settings are
the `port` it listens on, 22 by default, the `host_key_source`, the file on the machine
that retains its host key, so the key never enters the store, at a location its adapter chooses where
it names none, and the `host_key_store`, where the
initramfs finds that key: `early_file` by default, an early file of the bootloader, readable by
anyone with the disk, or `trusted_platform_module`, the TPM of the machine, at an index its
adapter chooses, which only a start whose
PCRs 4 and 9 match a prediction of the bootloader reads. It reads the `pipe` of the unlocking, through which a session hands a typed key to the
unlock that waits for it.
