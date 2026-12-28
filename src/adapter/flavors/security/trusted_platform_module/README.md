# Trusted platform module

The port `flavors.(flavor).security.trusted_platform_module`, an `Option`: the trusted platform
module of the machine, a processor of cryptography on its board or in its firmware that retains its
keys apart from the memory of the system and measures every start. The flavor offers it to its
programs: the device through which they reach it, the resource manager that shares it among
them, and the tools that use it. Who uses it is a grant of the authorization of the flavor, never
a setting of this port or of its adapter.

Its interface offers what seals a secret to the starts of the machine, so a port that retains a
secret in the module, such as the endpoint of the unlocking, knows no tool of it. Its `sealing`
states the `program` that receives the program of the starts of the bootloader, the file of the
secret and the first index of NV, and seals that file to the measurements of every start the
bootloader states, and the `verification`, the program the bootloader runs with its starts to
compare the measurements of the current start with their prediction. Its `unsealing` states the
`program` of the initramfs that receives the first index of NV and the path of the target, and
writes the secret there where the measurements of the current start release it, its `contents`,
which the initramfs contains for it, and its `modules`, which the initramfs contains on demand.
The program succeeds where it released the secret and fails where the start released nothing.
