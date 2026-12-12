# Cryptsetup

The adapter `cryptsetup` of the port `system.storage.unlocking`: every encrypted place, a partition
or a volume, is a volume of LUKS that `cryptsetup` opens in the initramfs under the mapper name of
its place, such as `/dev/mapper/system-vault` for the partition `vault` of the pool `system` or
`/dev/mapper/system-disk-vault` for the volume `vault` below the partition `disk`, from the device
its contributor states, such as `/dev/disk/by-partuuid/<identifier>` of a partition or
`/dev/mapper/<group>-<volume>` of a volume of LVM, as a block device step once the device manager
of the initramfs has settled every device, so the links below `/dev/disk` exist, once the early
step after which the device exists has run, such as the activation of the group of a volume, and
once the console has its layout, so a passphrase is typed with the keyboard of the machine. No
opened device is seen by the firmware, so its `firmware_drivers` is none.

The adapter realizes a policy that is a single factor, a disjunction of factors, or a conjunction
of a passphrase with a factor `fido2` or a disjunction of them, and so is its recovery, and it tries every factor of the policy and then every factor of the recovery, in their
order: a factor whose key is a file unlocks with that file in the initramfs, and a factor whose key
is typed requests it on the console. The attempts form a nested plan whose step is the first factor
and whose rescue is the next one, so a key file that is missing or wrong leads to the passphrase.
A factor `fido2` alone or in a disjunction is an error at its policy, since a card alone opens
no volume. A policy of another form, and a factor that is no entry of
`system.storage.unlocking.factors`, are
errors.

`cipher_modules` are the modules of the kernel the cipher of the volume needs, `xts` by default
for the default cipher `aes-xts-plain64`, and `discard_requests` is `forwarding` when the volume
passes the discards of its file systems to the device, or `refusal` by default.

The running system receives the tools of `cryptsetup`, and its device manager the rules of the
device mapper, `device_mapper_rules` of the platform, so every unlocked volume is linked by the
identifier of what it contains. The modules of FireWire are blacklisted,
since a device on FireWire could read the memory of an unlocked volume.

The setting `format` states how an installation formats the volume: its `version`, LUKS2 by
default, its `cipher`, `aes-xts-plain64`, its `hash`, `sha512`, and its `key` with its `size`,
512 bits, and its `derivation`, argon2id, and its `identifier`, the UUID of the header of LUKS,
none by default, so the writer gives the volume the identifier of a disk that already exists and a
bootloader that opens the volume by that identifier finds it at once. An identifier names one
header, so it beside more than one encrypted partition is an error.

Its interface states its `writer`, the program `luks-writer`, which encrypts the content of a file
in place as a volume of LUKS in its `format`, with the key in the file it receives, through the
reencryption of `cryptsetup` that runs without the device mapper and without the journal of its
resilience, which a file in a build that is written anew on any failure does not need, and where it receives a third
file, adds every line of that file as a slot of its own, such as the passphrase a person types
into a bootloader that opens the volume, so a writer of a disk encrypts
an image in the sandbox of a build. The volume keeps its `overhead`, the last 32 MiB of the file,
for the header and the shift of the data, so the content fills the file apart from them. Its
`key_source` is the source of the first factor of the policy whose key is a file: the writer of
the disk fills that source with a random key, which needs no cost of derivation, so the key is
derived with the least memory and time the format admits.

The initramfs contains `cbc` among the modules of `modules.demand`: the module `encrypted_keys`,
which `dm_crypt` needs, requests the cipher `cbc(aes)` while it loads, and the kernel loads it
through `modprobe` of the image.

Its `installation` states `luks-probe`, which finds a header of LUKS through `signature-probe` and,
where the format states an identifier, compares it, and where the install names a key, a contradiction
in every header that key does not open, so an install with consent encrypts anew a volume another
key locks, such as one an earlier install encrypted with another passphrase, `luks-creation`, which formats the device in
the `format` of the volume with the key file it receives at the least cost of derivation the format
admits, since that key is random, and adds every line of the file it receives as a slot of its
own at the full cost of its derivation, such as the key of each card `cymenixos enroll` wrote, `luks-opening`, which opens the device as
`/dev/mapper/<name>` with the key file it receives or the passphrase cryptsetup requests, and
`luks-closing`, `luks-addition`, the `addition` of its `enrollment`, which reads keys from its
standard input, one per line, and for every open volume of LUKS, which `/sys/block/dm-*/dm/uuid`
names with `CRYPT-LUKS`, on every device below it, finds a key that opens the device with
`cryptsetup open --test-passphrase` and adds a slot at the full cost of its derivation for every
other key that opens nothing yet, so it is idempotent, and fails where no key opens a device or no
volume of LUKS is open, `luks-growth`, which grows an opened volume to its partition with
`cryptsetup resize`, without a key, since every opening, of the initramfs and of `luks-opening`,
states `--disable-keyring`, so the volume key stays in the table of the device mapper, from which
`cryptsetup resize` reloads it, and never in the keyring of the kernel, from which it would need a
passphrase again, and `luks-encryption`, its `migration`: where `luks-probe` finds a plaintext
ext4 or btrfs instead of a header, it ends with the status `migration`, and `luks-encryption`
encrypts the partition in place with `cryptsetup reencrypt --encrypt` in the `format` of the
volume, giving the header the 32 MiB at the end of the partition that the file system gave up
before, and adds the passphrase of the file it receives. Opening and closing leave a volume that is already open or closed as it is, `luks-closing` prints
`luks-closing: <name> closed` where it closes one, and
both run without the device manager of the system, as the initramfs does.

A partition of a pool of several disks has a copy on every disk, and the pool states every copy
with its role and its device. The copy on the first disk opens as `<pool>-<partition>`, every
other one as `<pool>-<partition>--<role>`, the `copy_mapper_name` of the core, whose two dashes
keep it apart from a volume below the partition, such as `<pool>-<partition>-<volume>`. A volume
has one copy. Where a partition has more than one copy, a factor whose key is a file opens every copy with that
file in one program of busybox. A factor whose key is typed is always such a program: it keeps the
named pipe `/run/cymenixos/unlocking` open, the `pipe` of its interface, asks
`Enter passphrase for <pool>-<partition>` on the console without its echo and writes what the
person types into that pipe, reads the first key that arrives there, from the console or from a
session of the endpoint, and gives it to cryptsetup for every copy, once for all of them. An empty
key asks again, and after three keys that open nothing the factor fails. The step `unlocking <pool>-<partition>` waits for the
device of every copy and ends once every copy is open, so a subpool that spans the copies, such as
a pool of ZFS, starts after all of them.

A machine with several encrypted partitions, such as a pool of the system on one disk and a pool of
data on another, asks once: the steps of the partitions follow one another, and the first key that
opens a partition, the typed key or the key a conjunction with cards derives, is kept in
`/run/cymenixos/unlocking.key`, readable by root alone, in the memory of the initramfs. Every later
partition tries that key first and asks only where it opens nothing, and the step
`unlocking key removal`, after every partition, removes the file before the initramfs hands over.

A conjunction of a passphrase with cards is one attempt that asks for the passphrase as the
console does, and writes the challenge, every card as its relying party and its salt, to
`/run/cymenixos/unlocking.challenge` beside the pipe. A passphrase from the console or a session
asks every device of `/dev/hidraw*` whose report descriptor begins with the usage page of FIDO,
`0xF1D0`, so the keyboard of a card that types one time passwords stays silent, waiting up to
sixty seconds for one, which the console asks to plug in, so a card plugged in within that minute
after the passphrase spends no attempt, through `fido2-assert`
with the hmac-secret of a resident credential, since the initramfs has no database of udev for
`fido2-token -L`, and the key of a slot is the SHA-256 of the passphrase, a
newline and that hmac-secret in base64, in hexadecimal, so the passphrase alone opens nothing, and
neither does a card. A line `key:` followed by keys, which a client derived with its own card,
opens the volume with those keys directly. The initramfs then contains `usbhid`, `hid_generic`,
`xhci_pci` and `ehci_pci`, so the card of the machine answers.
