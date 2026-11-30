# Linux

The adapter `linux` of the port `system.storage`: the root of the file hierarchy of Linux, `/`,
which the initramfs of every flavor mounts from the file system the root names before it switches
into it. Its interface states the root of its node, and the checks of the root that
`root_errors` of `src/core/storage` states are its errors.
