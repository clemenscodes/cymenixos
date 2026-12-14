# Passphrase

The adapter `passphrase` of the port `system.storage.unlocking.factors.(factor)`: a passphrase that
the owner types on the console or at `cymenixos unlock` when it is requested. Its setting
`passphrase`, none by default, is a secret of `src/core/secrets`, such as `./passphrase.age` beside
the setting, which its key names as its `source`, so `cymenixos deploy` and `enroll` read the
passphrase from that secret and the owner types it at no install, only where the disks are
unlocked. It depends on the adapters of the secrets of every flavor,
`flavors.(flavor).security.secrets`, as a `required_map`, so a machine without one is an error at
the adapter, and a secret that no adapter of the secrets of a flavor claims, or two claim, is an
error at the setting.
