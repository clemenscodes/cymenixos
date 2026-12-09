# Passphrase

The adapter `passphrase` of the port `system.storage.unlocking.factors.(factor)`: a passphrase that
a person types on the console or at `cymenixos unlock` when it is requested. Its setting
`encrypted_file`, none by default, names a copy of the passphrase in a file of age, encrypted for
the keys of age in the slots of PIV of the cards of the person, which its key names as its
`source`, so `cymenixos deploy` decrypts the passphrase with a card and the person types it at no
install, only where the disks are unlocked.
