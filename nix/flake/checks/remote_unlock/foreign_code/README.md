# Foreign code

`access_key` and `access_key.pub` are a pair of keys of SSH of the type ed25519 that only the gate
uses: the target accepts the public key in its endpoint, and the gate logs in with the private key
through the port QEMU forwards. The pair opens nothing but the machine of the gate.
