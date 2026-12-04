# Foreign code

`access_key` and `access_key.pub` are a pair of keys of SSH of the type ed25519 that only the gate
uses: the running system, the system in memory and the endpoint of the target accept the public
key for root, and the gate deploys and unlocks with the private key through the port QEMU
forwards. The pair opens nothing but the machines of the gate.
