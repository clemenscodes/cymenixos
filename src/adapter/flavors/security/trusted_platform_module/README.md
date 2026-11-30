# Trusted platform module

The port `flavors.(flavor).security.trusted_platform_module`, an `Option`: the trusted platform
module of the machine, a processor of cryptography on its board or in its firmware that keeps its
keys apart from the memory of the system and measures every start. The flavor offers it to its
programs: the device through which they reach it, the resource manager that shares it among
them, and the tools that use it. Who uses it is a grant of the authorization of the flavor, never
a setting of this port or of its adapter.
