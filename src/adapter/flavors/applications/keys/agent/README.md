# Agent

The port `flavors.(flavor).applications.keys.agent`, an `Option` and a role of a person: the agent
that keeps the private keys of a person, requests the passphrase of a key where it needs one, and
signs and decrypts with them. The node of a flavor is the agent of every user, and
`preferences.(user).applications.keys.agent` states the agent of one user. Its setting
`trusted_keys` states every public key the person trusts, by the file that contains it and by its
fingerprint, so a signature by such a key never warns that the key is not certified. Its interface
offers `signing_program`, the program that signs, which another role, such as the client of a
version control system, reads to sign with the keys of the person.
