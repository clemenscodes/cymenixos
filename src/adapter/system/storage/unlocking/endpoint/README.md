# Endpoint

The port `system.storage.unlocking.endpoint`: the early remote shell of the unlock, an option of a
machine whose owner unlocks it from afar. Its settings are the `authorized_keys`, the public keys of
SSH that log in to the initramfs, such as keys of the type `sk-ssh-ed25519` on the cards of the
owner, the `port` it listens on, 22 by default, and the `host_key_source`, the file on the machine
that keeps its host key, which the initramfs receives as an early file, so the key never enters
the store. It reads the `pipe` of the unlocking, through which a session hands a typed key to the
unlock that waits for it.
