# Rescue initramfs

The part `rescue_initramfs` of the adapter `coreboot`: the initramfs of the rescue in the flash,
compressed with zstd, with busybox and dropbear, both linked statically, so it needs no library.
Its `/init` mounts the file systems of the kernel, brings every wired interface of Ethernet up and asks
for a lease with `udhcpc`, leaving out every wireless one and every other kind, such as a tunnel, starts dropbear on the port of the rescue
without passwords and without the forwarding of ports and agents, with the keys of the cards of
the owner for root, states `rescue: ready` on the console and keeps a shell on the console. Its
host key comes from an archive the writer adds behind it, `/etc/dropbear/dropbear_ed25519_host_key`,
so the key never enters the store; until then dropbear creates one of its own.
