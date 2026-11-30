# Cryptsetup

The adapter `cryptsetup` of the port `system.storage.unlocking`: every encrypted partition is a
volume of LUKS that `cryptsetup` opens in the initramfs as `/dev/mapper/<pool>-<partition>`, from
`/dev/disk/by-partuuid/<identifier>`, as a block device step once the device manager of the
initramfs has settled every device, so the links below `/dev/disk` exist, and once the console has
its layout, so a passphrase is typed with the keyboard of the machine.

The adapter realizes a policy that is a single factor or a disjunction of factors, and so is its
recovery, and it tries every factor of the policy and then every factor of the recovery, in their
order: a factor whose key is a file unlocks with that file in the initramfs, and a factor whose key
is typed requests it on the console. The attempts form a nested plan whose step is the first factor
and whose rescue is the next one, so a key file that is missing or wrong leads to the passphrase.
A policy of another form, and a factor that is no entry of `system.storage.unlocking.factors`, are
errors.

`cipher_modules` are the modules of the kernel the cipher of the volume needs, `xts` by default
for the default cipher `aes-xts-plain64`, and `discard_requests` is `forwarding` when the volume
passes the discards of its file systems to the device, or `refusal` by default.

The running system receives the tools of `cryptsetup`. The modules of FireWire are blacklisted,
since a device on FireWire could read the memory of an unlocked volume.

The setting `format` states how an installation formats the volume: its `version`, LUKS2 by
default, its `cipher`, `aes-xts-plain64`, its `hash`, `sha512`, and its `key` with its `size`,
512 bits, and its `derivation`, argon2id.
