# Foreign code

`access_key` and `access_key.pub` are a pair of keys of SSH of the type ed25519 that only the gate
uses: the endpoint of the target accepts the public key for root, and the gate reads the challenge
and sends the derived key with the private key through the port QEMU forwards. The pair opens
nothing but the machine of the gate.
