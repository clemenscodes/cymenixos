# The gate of the deployment over SSH

A running system in QEMU with a blank disk beside its own admits root over SSH with the key of
`foreign_code`, through the remote shell `dropbear` and a lease of `udhcpc`, and QEMU forwards a
port of the gate to its port 22. Once its login prompt appears and its SSH answers, the gate runs `cymenixos deploy`
on its own side with that key and a socket in place of the socket of pcscd of a person, which
the installation must receive through a forwarding into the system in memory: it sends the image of a system in memory, the `memory_machine` of
the platform with that key, the serial console and the guest drivers of QEMU, kexecs into it, sends the closure of the target and
installs the target onto the blank disk with the consent to overwrite it, which the deployment
gives for the serial its declaration names, without a flag, a passphrase and a
secret of the gate at `/var/lib/deployment/secret`, and restarts. The deployment gives the system
in memory a host key of dropbear the gate creates, and fails unless that system shows this key. The target starts from that disk through BIOS, its root a volume of LUKS with the
endpoint `dropbear` and the adapter `wired_board` of `system.hardware.model`; once it asks for the
passphrase, the gate hands it over SSH into the initramfs, and fails unless the endpoint shows the
host key the install provisioned from its file of age in `secrets`, so the target unlocks from
afar at its first start, without a person at its console. Once the target reaches its login
prompt, the gate logs in over SSH and fails unless the secret is there, with its content and the
mode `0400`.
