# transition_infrastructure_storage_key_store_run_directory

The adapter of the port `key_store` that retains the key of the unlocking in memory, as the file
`/run/cymenixos/storage/unlocking.key`. Reading the key reports its path where the file exists.
Creating it makes the directory with the mode 0700, writes 64 bytes of `/dev/urandom` into a draft
with the mode 0400 and renames the draft over the key, so a key is either whole or absent. The
directory is a setting of the adapter, `/run/cymenixos/storage` by default, so a test can use a
temporary directory instead.
