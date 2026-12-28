# Secret replacement

`emulation.secret_replacement { configuration }`: the configuration of a check with a test value in
location of every secret, since no check reaches a card of the owner, and the records the probes of
the check read. It assembles the machine, reads every secret it offers in the channel `secrets` and
every secret the home of an account offers in the channel `home`, with that account as its owner,
and has `test_values` generate one test value for each, encrypted for a test identity. Every flavor
with secrets then hands each selected adapter of the secrets its `replacement`: the adapter `age`
the test identity and the directory of the encrypted test values, `<key>.age` for every key, and
the adapter `sops` the test identity and `document`, one document of sops with every test value at
the path of its key, so the adapter decrypts each secret from its test value instead of its
source. It reads the offers of a machine assembled with placeholders instead of those
replacements, so a configuration that states no identity of its own still assembles, and the
offers of an adapter that offers them per flavor through `entries` for every flavor.

It yields the replaced `configuration`, `replacement`, the function that applies the same test
values to every related configuration, such as the machine of an account, and `secrets`: `published`, every secret the adapter writes, with
its `path` below `/run/secrets`, its `owner`, root for a secret of the machine, its `mode` without
the leading zero as `stat` prints it, its `plain` test value and and `provided`, every secret the adapter provides at a
path of its own, with that `path` and its `mode`.

A factor of the unlocking whose interface names a secret it reads, such as the passphrase that
`cymenixos deploy` and `enroll` decrypt, receives a test value as well: its key is the
`secret_name` of the factor, and every setting of that factor whose value is its `source` is
replaced with the encrypted test value, which the adapter `age` with its `replacement` decrypts
with the test identity through `cymenixos card decryption --identity`.
