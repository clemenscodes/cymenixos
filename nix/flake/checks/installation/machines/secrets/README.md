# Secrets

The secrets of the target of the gates `installation` and `storage_plan`, which the build generates:
a key of age of the machine, encrypted as `machine_key.age` for a second key, `card_key.txt`, in place of
the cards of an owner, and `secrets.yaml`, a file of sops encrypted for the key of the
machine with the secret `probe`, a test value. Neither is a secret of any machine.
