# Deployment onto the storage of the design

This note is a plan under `docs/plans`, so it decides nothing. It is the path to a machine whose
storage follows `docs/ARCHITECTURE.md` under "Storage" and the decisions of the owner of
2026-11-29 in `docs/ROADMAP.md`: several disks as one pool of ZFS, a `/boot` that never fills up,
and the unlock from afar. It brings over the designs of the issues #253 (a root on ZFS) and #254
(the unlock from afar) of the earlier igris on its branch `legacy`, and the method of
nixos-anywhere for a deployment over SSH. The first real machine to receive it has one disk on
SATA and Libreboot; the machine it is for has three disks of NVMe and UEFI. Every step is written
for a pool of one to any number of disks, so the same code serves both.

## The storage

```nix
system.storage.pools.system = {
  adapter = "gpt";
  disks = [ <every disk of the machine> ];
  firmware.adapter = "<uefi or bios; none for libreboot>";
  partitions = {
    boot = {
      position = 1;
      size = "16G";
      subpool = {
        adapter = "lvm";
        volumes = {
          boot = {
            size = "2G";
            growth = { reserve = "1G"; step = "1G"; limit = "16G"; };
            filesystem = { adapter = "ext4"; mount_point = "/boot"; };
          };
        };
      };
    };
    vault = {
      position = 2;
      encryption = "ciphertext";
      subpool = {
        adapter = "zfs";
        adapters.zfs.layout = "<raidz1 for three disks; none for one>";
        volumes = {
          root.filesystem = { adapter = "zfs"; adapters.zfs.lifetime = "start"; };
          nix.filesystem = { adapter = "zfs"; mount_point = "/nix"; };
          persist.filesystem = { adapter = "zfs"; mount_point = "/persist"; };
        };
      };
    };
  };
};
```

- `/boot` is plaintext ext4 on LVM, which every GRUB reads without a passphrase, the one of
  Libreboot in the flash among them. The kernels never block a switch: the volume grows by its
  rule `growth` before a transition writes boot files, and the oldest generations its rule
  `retention` does not retain go before anything else.
- `vault` is ZFS on LUKS, `raidz1` across three disks or a single vdev on one, so the same
  declaration differs only in its disks and its layout. Every copy of `vault` is a volume of LUKS,
  which the initramfs opens with the factors entered once, and the pool lives on the opened
  devices, so not even the names and sizes of its datasets are in plaintext. Every dataset is a volume of
  the subpool, which creates it as `lvm` creates its volumes, and its file system `zfs` states its
  mount point and its `lifetime`, as a subvolume of `btrfs` does: `root` with the lifetime `start`
  returns to its empty snapshot at every start, as the impermanence of #253 does with
  `zfs rollback`. The root takes its mount point from `system.storage.root`, and the bootloader
  states `files.mount_point = "/boot"`.
- Every card of the owner has a keyslot of its own in every copy, and a slot of recovery where the
  policy names one. The factor of a card is `fido2` through `hmac-secret`, which the YubiKeys and
  the Nitrokeys of the owner share: the initramfs sends the salt and the identifier of the
  credential, the card answers with a touch, and the key of a slot derives from the passphrase and
  that answer. After every unlock the initramfs renews the salt of the slot it opened, so a
  recorded answer opens nothing later.
- The backups of `vault` land in the dataset `storage/backup` of the existing raidz2 pool
  `storage` of the machine with three disks, which encrypts them natively where they land, so the
  pool retains its data and needs no new format; `zfs send` and `zfs recv` meet in a pipe on the
  machine itself. That pool joins the declaration as a second pool, which the installation finds
  present and never writes.
- The derivation of argon2id costs a start in QEMU some ten seconds for every copy, since the
  installer measures its cost on its own processor; one key of the volume shared by every copy
  would derive once, which the plan of D3 weighs.
- Nothing is decrypted before the initramfs, so the initramfs unlocks after the network is up.

## The milestones

Every milestone is a gate in QEMU first, with one disk and with three, and then the machine with
one disk. The unlock from afar serves desktops that are far from their owner; a laptop is unlocked
at its console and reaches the endpoint over a cable only to test it.

| Milestone | Content | Gate |
|---|---|---|
| D1 | done, gated by `zfs_installation_1`, `zfs_installation_3`, `zfs_installation_1_encrypted` and `zfs_installation_3_encrypted`; the subpool `zfs`: a pool on the partition of that name on every disk with its `layout`, on the copies of LUKS that the unlocking opens all at once where the partition states `ciphertext`, a dataset for every volume with its mount point, `wipe` through a rollback to the empty snapshot, the probe, the creation, the opening through `zpool import` in the initramfs, and the closing; the module of ZFS built for the kernel of the flavor | `zfs_installation`: install onto one disk and onto three, boot, write a file to `/persist` and to `/`, boot again, find the first and not the second |
| D2 | done, gated by `boot_growth`; the boot volume that never fills up: the rule `growth` of a volume of LVM with `reserve`, `step` and `limit`, the rule `retention` of the boot files, the computation of the space before a transition writes boot files, and the service of `lvm` that grows the volume once its reserve is reached | `boot_growth`: generations with large kernels until the volume grows, then until the oldest go, and a refusal before anything is written where neither helps |
| D3 | done, gated by `remote_unlock` for the passphrase and by `card_unlock` for the conjunction of a passphrase and a card: the factor `fido2`, `cymenixos enroll` and `cymenixos unlock`, and `cymenixos wake` with the wake of the network interfaces, gated by `network_wake`; `system.storage.unlocking.endpoint` with the adapter `dropbear`: the network of the initramfs through `dhcp` or a static address on a wired interface alone, since a key of a wireless network would be a secret in the plaintext `/boot`, the keys of every account with the grant `machine_authority.act` and `origin.network`, and a session in which `cymenixos unlock <machine>` on the client answers the challenge of the card and sends the passphrase, which open every copy of `vault`; at the console the initramfs asks for the passphrase and challenges a card in its own port of USB; the same session is the shell of rescue wherever a step of the initramfs fails, beside the console, whose keyboard the initramfs contains | `remote_unlock`: the gate unlocks the machine over SSH into the initramfs, and a step made to fail leaves the session open |
| D4 | done, gated by `kexec_deployment`, with `--secret` for the files of the installation and `--image-secret` for the host key of the system in memory; the pool `memory`, the disks `memory_image`, the connection `udhcpc`, the remote shell `dropbear`, and the request `cymenixos deploy <host> <generation> --image --closure --overwrite --passphrase-file` with the adapter `ssh_client`; the deployment over SSH: `cymenixos deploy <host> <generation>` copies a system of the installation that lives in memory, kexecs into it, copies the closure of the generation, and runs `cymenixos install --overwrite <serial>` for every disk the person names, then reboots; a failure leaves the system in memory reachable over SSH | `kexec_deployment`: a machine of NixOS in QEMU, deployed over SSH onto the storage above, boots and unlocks over SSH |
| D5 | the first real machine, over SSH, with the plan of `docs/plans/HARDWARE.md` for what QEMU cannot show; the deployment replaces its disk, and NixOS goes with it, since the endpoint of D3 and the rescue of D6 replace it as the fallback | the machine boots, unlocks from afar and runs its desktop |
| D6 | done in QEMU, gated by `flash_rescue`: the port `system.hardware.firmware.flash` with the adapter `coreboot`, a GRUB with the keys of the cards embedded, a signed menu with a superuser, the fallback to a signed rescue with dropbear in the CBFS; the plan `signature` signs the boot files, gated by `flash_signed_boot`; the protection of the flash, gated by `flash_protection`; the system of rescue in the flash of a machine of Libreboot: a kernel and an initramfs with the network and the endpoint of D3 in its CBFS beside GRUB, the entry of GRUB that starts it where the start from the disk fails, and the protections below | `flash_rescue`: the image of the flash boots in QEMU through coreboot and SeaBIOS, its GRUB refuses a kernel without a signature of an enrolled card, falls back to the rescue where the disk does not start, and the rescue takes a key of the owner over SSH and refuses every other |

D4 needs nothing on the machine but SSH and kexec, as nixos-anywhere does, so no stick is needed
to deploy, and D3 makes every failure of a start reachable over SSH. A failure that leaves no
bootable disk, such as a loss of power while the disk is written, needs a source outside the
disk: a pool of several disks retains a copy of the boot partitions on every disk, and a machine of
Libreboot has the system of rescue of D6 in its flash.

## The access to the rescue and to the unlock

What the flash or the plaintext `/boot` contains can be read by whoever has the machine in hand or is root
on it, so neither ever contains a secret, only public keys and hashes.

- **Only the owner logs in.** The endpoint is `dropbear`, which accepts keys of FIDO2 of the type
  `sk-ssh-ed25519@openssh.com`: one key generated on each YubiKey and each Nitrokey of the owner,
  each enrolled alike, so no hardware key is a weaker fallback, as the model of the earlier
  igris enrolls every card alike. No password, no interactive login, no forwarding of an agent or
  of a port.
- **The host of the rescue is a host of its own.** Its host key differs from those of the
  system and of the initramfs, so the client pins it under a name of its own, and a key copied
  from the flash never passes for the running system.
- **No secret crosses the session alone.** `cymenixos unlock` on the client answers the
  challenge of a factor with the card of its person, as "Wake and unlock from afar" in
  `docs/ARCHITECTURE.md` states, so a session to a host that imitates the rescue receives no key
  that opens the disks by itself.
- **The flash runs only what a card of the owner signed.** Its GRUB checks the signature of every
  kernel and initramfs with `check_signatures` against the public keys of the OpenPGP applets of
  every card, embedded into its core, the rescue in the flash among them, as phase 3 of the
  earlier igris signs on the card.
- **The menu of GRUB in the flash needs the password of its superuser** to be edited or to reach
  its command line; a start of an entry needs none. The flash contains the hash of the password.
- **The flash protects itself against writing.** coreboot sets the lock of the configuration of
  its controller and the protected ranges of SPI at every start, so neither a compromised system
  nor its root rewrites the flash; only an external programmer does.
- **The rescue starts only when it is needed,** through the fallback of the GRUB in the flash
  once the start from the disk fails, or by its entry, and it contains no key of WireGuard, of age or
  of the disks, so it is reached in the local network or through a tunnel that ends there.

What remains is the person with the machine and an external programmer, who can rewrite the
flash; the data stay encrypted on the disks, and no key of them is ever on the machine.

## Open points for the owner

None. Secure Boot for the machines of UEFI, the port `system.startup.signature`, retains its keys in
the slots of PIV of the cards, decided by the owner on 2026-12-04: every card has its own key of
the database, every certificate of them is in `db`, so either card signs, and PK and KEK live in
other slots of PIV. The key of the database signs GRUB alone, which checks every other file with
the OpenPGP key of the cards, as the flash of nani does. It is built and gated in QEMU with OVMF
and keys of its own first; the keys reach the firmware of a real machine last, on the command of
the owner, with the reset to the keys of the factory as the way back.

## Learnings of the first deployment onto nani

- **A protection that cannot be undone comes last.** The first flash of nani locked itself, so
  every fix of the flash that followed needs an external programmer. The `lock` of the
  `protection` is off by default now; it is the last step, on the owner.
- **The early archive is packed at `cymenixos boot` alone**, where it is signed. An activation
  that packed it again at every start broke its signature at the next start.
- **The storage check of a running system closes only what it opened.** `zfs-closing` exported
  the pool of the running root and failed `cymenixos boot`; it now retains the pool of
  the root of the running system.
- **The signature reaches the card through `pcscd`.** The daemon of the cards owns the reader,
  so the keyring of the signature uses `disable-ccid` and `pcsc-shared`.
- **A card has more than one HID device.** A YubiKey shows its keyboard of one time passwords
  beside its device of FIDO; the initramfs asks only devices whose report descriptor begins with
  the usage page `0xF1D0`.
- **One card per enrollment.** A second resident credential of the same user replaces the first
  one on its card, so `cymenixos enroll` refuses while more than one card is plugged in.
- **Keys that bypass the card never stay.** The keys `enroll` derives are added as slots, tested,
  and shredded on both machines; the vault retains slots of the cards alone.
- **The host keys stay stable.** A machine retains its host key through a new installation, the
  system in memory gets its key through `--image-secret`, and the client pins every one of them.
- **The flash of a ThinkPad W541** is two chips, `SPI1` of 8 MiB and `SPI2` of 4 MiB, side by side
  near the reader of SD cards, reached with the board out of the case; the README of the flash of
  nani records the wiring of the Pico and the split of the image. The protection of the flash is the setting `protection` of the flash: the writer replaces
the BIOS region of the saved image of Libreboot with coreboot built from its own configuration
with the lock of the controller, read only as a whole and writable in SMM alone, retains its
descriptor, its ME and its GbE, and starts its GRUB as `fallback/payload`, which removes SeaBIOS
and its menu, the path around the signatures; the graphics need no SeaBIOS, since coreboot sets
up the framebuffer through libgfxinit. The gate `flash_protection` shows the build and the
replacement; the lock itself shows in the log of coreboot at the first start on the machine. The
plan `signature` signs the boot files, gated by `flash_signed_boot`.
