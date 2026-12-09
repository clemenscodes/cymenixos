# Endpoint

The port `system.storage.unlocking.endpoint`: the early remote shell of the unlock, an option of a
machine whose owner unlocks it from afar. Its settings are the `authorized_keys`, the public keys of
SSH that log in to the initramfs, such as keys of the type `sk-ssh-ed25519` on the cards of the
owner, the `port` it listens on, 22 by default, the `host_key_source`, the file on the machine
that keeps its host key, so the key never enters the store, and the `host_key_store`, where the
initramfs finds that key: `early_file` by default, an early file of the bootloader, readable by
anyone with the disk, or `trusted_platform_module`, an index of NV of the TPM of the machine
from `sealing_index` on, 0x13C0000 by default in the range of the owner, which only a start whose
PCRs 4 and 9 match a prediction of the bootloader reads. It reads the `pipe` of the unlocking, through which a session hands a typed key to the
unlock that waits for it.
