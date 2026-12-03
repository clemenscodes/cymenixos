# Key file

The adapter `key_file` of the port `system.storage.unlocking.factors.(factor)`: a key in a file at
its `path` in the initramfs. The bootloader receives the file as an early file whose content it
reads from its `source` on the machine, so the key never enters the store.
A source in the store, which every account reads, is an error at `source`.
Its interface states the key by its path and its source.
