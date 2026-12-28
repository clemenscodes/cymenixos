# Handoff of the oro redeploy, 2026-12-14 to 2026-12-15

This is a working note. It decides nothing; the documents directly in `docs` bind. It lists what
went badly wrong while oro was redeployed, what was fixed, and what is still broken, so that the
next session starts from the truth and not from a summary that sounds better than it was.

## The state of oro

- oro is installed anew from amaru and runs at 192.168.178.250 in every stage: the system in
  memory, the unlock endpoint of the start and the installed system.
- Both cards (fingerprints `c32a0d2682da1937` and `200b2fea59b7920b`) are enrolled for the FIDO2
  factor, and the start opens with the typed passphrase and one touch. The one touch at the start
  opened all 27 secrets of the machine.
- The last deploy did not end on its own. It waited for the installed system to admit the
  account at 192.168.178.250 while `/etc/ssh/ssh_known_hosts` on amaru names oro only as
  `oro,oro.local,192.168.178.43`. It was stopped by hand after oro was up.
- It ran with the target `192.168.178.250` instead of `oro`, because `~/.ssh/config` of amaru adds
  `RemoteForward` lines for `oro` into `/run/user/1000`, which the system in memory lacks.

A deploy that runs from start to end without a hand on it has **not** been shown on a real machine
yet; the night after, the gate `deploy_rehearsal` shows it in QEMU with emulated cards.

## Disasters of this session

Each of these reached the owner's real machine or the owner's cards. None of them may happen again.

1. **The unlock after a deploy's restart opened the disks without the passphrase.** It took the
   passphrase from `passphrase.age`, so anyone with a card and its cached PIN opened the disks of a
   powered-off machine without knowing anything. Reverted; the case
   `the_unlocking_after_the_restart_asks_the_owner_for_the_passphrase` retains it so. Every unlock takes
   the typed passphrase; `passphrase.age` only feeds enrollment and installation.
2. **The deploy linked amaru's own gpg-agent as a remote agent** (`gnupg-remote/<host>`), so
   `card-pinentry` asked its own agent, which answered at once from the cache of the race. The
   owner saw no pinentry for hours, the PIN of the card went into an unlock as its passphrase, and
   oro burned all three unlock attempts and fell into an emergency shell. The link is removed.
3. **`card-pinentry` used one cache id for every PIN and passphrase and believed
   `GET_PASSPHRASE --clear` clears it** (no such option). A cached PIN answered for a passphrase.
   It now sends `CLEAR_PASSPHRASE` before every request.
4. **The deploy targeted a stale address.** The system in memory and the start took 192.168.178.43
   through DHCP while the declaration states 192.168.178.250. The deploy waited at the wrong
   address; I declared oro "black" while its system in memory ran fine. Both now take the declared
   wired fixed address through the interface of the port of the network connection.
5. **Card PIN tries were burned.** A mistyped PIN was never asked again; card 31861924 dropped to
   2 of 3 PIV tries. The race also logs in every card of a location with one PIN, so cards with
   different PINs lose tries.
6. **Agents broke the tree while the owner waited.** A half CTAP implementation, a foreground gate
   of 30 minutes chained behind edits, and edits during frozen builds blocked deploys again and
   again. All agents were stopped; nobody else edits the tree during a live deploy.
7. **I killed the control master of the system in memory** to unblock a waiting location, which broke
   the running deploy, and I restarted oro without warning while the owner worked on it.
8. **The touch policy of the PIV age keys was `ALWAYS`**, so every secret wanted its own touch. Both
   cards got a new P-256 key with `CACHED` in slot 82 (the old keys are deleted); every secret of
   oro and nani is resealed for the new recipients `age1yubikey1qw9z6tale…zejv2` and
   `age1yubikey1qv8lc5kx…dp6elt`, and oro's also for its two one-touch X25519 recipients.

## Fixed in this tree, verified on the real machine

- Sessions to the system in memory and the installation run without a terminal (`-t` made dropbear
  lose its pty and every command end silently with status 1).
- The installation has its own ssh connection with every forwarding, so no older control master
  retains stale forwardings; the closure socket arrives.
- The preparation sends only the paths the system in memory lacks, over stdin.
- An older system in memory leaves a store an aborted installation joined before it imports; the
  installation leaves the joined store lazily; the closing of a ZFS pool waits a bounded time for a
  pool a program that just ended still retains open.
- The public key file of a host with dots in its address retains its full name.
- A collection of cards ends once every declared card answered (it waited forever for a location
  without a card). The claim of that session that a card whose FIDO2 touch ran out is asked again
  was false: `fido2-assert` reports a touch that ran out as a refusal, which the repetition never
  took; the night after fixed it.
- The boot files are signed only when their signature no longer matches their content, and every
  card plugged in at a location races with its own signing key under one PIN.
- The unlock endpoint's host key is unsealed through a link named `tpm2` (the multi-call program
  printed its tool list), so dropbear comes up at the start.
- Both wifi passphrases of oro were left out of the reseal because they share the name
  `passphrase.age`; they are resealed now.

## The night of 2026-12-15: the list above, item by item

No card was touched, no machine was deployed and nothing was committed. Every item below is covered by
pure cases of the gates `rust` and `evaluation`, and the gates `machine` and `deploy_rehearsal` ran
on the tree.

1. **Done: a window for every request of a card.** A new port `CardNotice` with the adapter
   `pinentry` shows a window through `PINENTRY_PROGRAM`, which `card-pinentry` sends to every agent
   as `GET_CONFIRMATION`, so it opens at every machine at once. The FIDO2 race reads `Touch ONE
   card for the disks of oro.`; a collection reads `Touch EVERY card ...` with `<n> of <m>
   answered, <k> still to touch` and is shown anew after every card that answers; the window closes
   when the race ends. The PIV decryption shows `Touch <the card here> for <purpose>.` after the
   PIN was accepted, until the worker has its answer. The signature of the boot files shows `Touch
   ONE blinking card for the boot files of <host>.` on every machine that signs. The cards cannot
   be named: two YubiKeys look the same to `fido2-token`, so the window counts them. Tried by hand
   against a real `gpg-agent` with a substitute pinentry: the window arrives as `SETDESC` and
   `CONFIRM`, and the end of the race makes the agent send the pinentry `SIGINT`, which closes it.
2. **Done: a wrong PIN is asked again.** PIV: the first token checks the PIN, a refusal asks again
   with `The PIN was wrong`, `fewer tries left` or `ONE try left; another wrong PIN locks it` from
   the flags of the token, a locked token ends with its error, and only an accepted PIN reaches a
   second token. FIDO2: `FIDO_ERR_PIN_INVALID` of `fido2-cred` asks again. Boot files: the first
   card here checks the PIN with `SCD CHECKPIN` in the loopback, without a touch, before any card
   signs, and asks again on `Bad PIN`; where that check cannot run, the old behaviour stays. A
   forwarded agent whose signature answers `Bad PIN` asks its machine again. The answer of the
   inquiry `PASSPHRASE` through `/definq` was tried against a real agent; not proven with a real
   card: the loopback inquiry of `SCD CHECKPIN`.
3. **Done: the losing FIDO2 card stops blinking at once.** On the owner's idea, a small repository
   in the form of `berkeley_packet_filter`, `github.com/clemenscodes/fido_device` at `65867d4`,
   wraps the few calls of libfido2 a race needs, the hmac-secret and `fido_dev_cancel`, with a safe
   API; its `unsafe` stays there, and cymenixos contains none. The reader asks every card through it
   and cancels every card still waiting once the race is decided, at the coordinator and at every
   location whose race another machine ended. Tried on the owner's cards: first through the example
   `race` of `fido_device`, then through `cymenixos card secret` with both cards plugged into amaru;
   the card not touched stopped blinking at once both times.
   **Not solvable in software for OpenPGP and PIV**, tried on the owner's cards on 2026-12-15: a
   card that waits for the touch of an OpenPGP signature or a PIV decryption goes on blinking until
   its own timeout. A reset of its USB device (`USBDEVFS_RESET`, the kernel confirmed it), the
   `ABORT` of CCID (refused, since pcscd claims the interface) and switching its port of the hub off
   and on (the card enumerated anew) all left it blinking; the hub retains its power, and neither
   PKCS#11, PIV, OpenPGP nor GnuPG knows a cancel. The repository `smart_card_reader` of these tries
   stays local and unpublished.
4. **Done: the OpenPGP signature takes either card with the same key.** GnuPG signs through the
   keygrip and takes the first card with it, so one card always signed. Every reader now gets a
   keyring of its own whose scdaemon reaches its card alone, `reader-port <number>`, through a
   scdaemon with `foreign_code/scdaemon-single-reader.patch`, since scdaemon 2.4 opens the reader
   zero alone only with that patch. Tried on the owner's cards: both blinked, the touched one
   signed.
5. **Done: no session of a deployment reads the configuration of SSH.** Every session runs with
   `-F none` and retains of `ssh -G` only where the host is and how it is trusted; the requests of
   the FIDO2 race to other machines run with `ClearAllForwardings=yes`. `cymenixos deploy oro`
   needs no IP address any more.
6. **Done, takes effect with the next switch of amaru:** amaru's `configuration.nix` names oro at
   192.168.178.250, nani names oro only there, without the fallback to .43. The deployment no
   longer depends on it: the session of the installed machine checks its key under the alias `oro`.
7. **Open, needs the owner: one touch for a whole switch is impossible while a switch uses two
   applets.** The secrets decrypt through PIV and the boot files are signed through OpenPGP; each
   applet has its own PIN and caches its own touch, so a switch whose boot files changed asks for
   two PINs (equal if the owner set them equal) and two touches. One touch needs either the boot
   files signed by the PIV key or the secrets sealed for the OpenPGP key, a decision of the owner.
8. **Open: `cymenixos switch --host`** has still not finished one real run.
9. **Open, proposal: the start at oro reaching the cards at amaru.** A design that fits the race:
   the start of oro races its own card and `ssh amaru cymenixos card secret ...`, authenticated by
   the host key oro unseals from its TPM, which amaru admits only for that forced command. It needs
   the owner's yes, since amaru then trusts the host key of oro.
10. **Blocked: nani is not deployed until its flash is written with a programmer.** Measured on
    2026-12-15, read only: nani starts from the GRUB of the coreboot flash, which reads the plain
    ext4 `/boot` on `sda1` (LVM `boot-boot`), and its vault is LUKS on `sda2`. `BIOS_CNTL` of the
    LPC bridge reads `0x2a`, BLE and SMM_BWP set and BIOSWE clear, so the flash was built with
    `lock = true`, which an agent armed and later took out of the declaration again; only SMM
    writes the flash, and only a programmer reaches it, which needs the whole machine taken apart.
    The declaration of nani since `bef2fbf` describes the target, the `linux_unlocker` in the
    flash and the whole disk encrypted, which the GRUB in the flash cannot start, so a deployment
    of it would lock the owner out. The next flash uses an image without `lock`, which retains the
    flash writable from the running system, and only then is the unlocker tried. A deployment
    no longer waits for an endpoint where none is declared (`remote_unlock` in `storage.json`), so nani is
    waits for an endpoint where none is declared (`remote_unlock` in `storage.json`), so nani is
    deployed from afar and unlocked at the machine once its flash allows it. The owner decided on 2026-12-15 that a deployment never depends on the firmware and the
    unlocker never depends on the disk. The `linux_unlocker` in the flash today still contains the
    challenge of the cards, the factors, the layers and the mount of `/boot` of the disk it was
    built for, so a deployment of nani works only while those stay as they were at the flash.
    Plan of the unlocker that depends on no disk:
    1. Every LUKS2 container gets a token `cymenixos-unlocking` at its installation: the lines of
       the challenge of the cards, the relying party and the salts, and the factors of the policy,
       such as `firmware /dev/mtd0`. The unlocker reads the token of every container, asks the
       cards and derives the key as today, sha256 over passphrase, card secret and digest of the
       flash.
    2. After the opening it activates every group of LVM and imports every pool of ZFS read only,
       mounts every block device and every dataset read only at `/boot`, the top of btrfs with
       `subvolid=5`, and takes the first `unlocker/menu` whose signature verifies. Its kernel
       builds in ext4, btrfs, xfs, vfat and ZFS. Before kexec it exports the pools, deactivates the
       groups and closes the containers.
    3. Its build reads nothing of the disk any more: no `early_opening`, no `layers`, no
       `early_mount`, only the platform and the public keys of the signature.
    Proven in `libreboot_installation` with two layouts for one flash, then flashed on nani with
    the programmer.
11. **Done: a location exists only while it answers.** A forwarded socket of `gnupg-remote` or
    `p11-kit-remote` that accepts no connection makes no location, for FIDO2 and for PIV.
12. **Done: `deploy_rehearsal` is green**, the first time on this tree: the deployment starts the
    system in memory, enrolls both cards, installs, restarts, unlocks with one passphrase, one touch
    and exactly one window and no PIN, opens the shell of the account, and every probe of the target
    passes. `machine` passed too; see the end of this note for the last run of every gate.

Also fixed that night:

- A FIDO2 touch that ran out is asked again, a pause of a second apart, until the race is decided:
  a location in the race of another machine goes on asking until that machine ends the race, so no location
  drops out before someone won.
- The outcomes of cards that received a new credential were stored under the wrong positions.
- The system in memory took every wired network of the machine, which udhcpc refuses, so the
  rehearsal did not even evaluate; it now takes only the networks with a fixed address.
- The old tree imported `card-pinentry` without `identifier_variables`, and `modules/security/gnupg`
  from a path that no longer exists, so amaru would not evaluate with this tree.
- The gates `format`, `line`, `word`, `deadnix` and `statix` were red at the commit of the day before.
- The rehearsal never reached the end of a deployment. Four causes, each found in a run of the gate:
  the start of the rehearsal machine lacked the driver of its network card (`8139cp`, `8139too`;
  oro names its `r8169`); `udhcpc` of the endpoint gave up after five tries and the start waited
  for it, so it now asks in the background until a server answers and the end of the start stops
  it; after the restart the name of the host no longer resolves, since the start announces none
  through multicast DNS, so the sessions to the endpoint and to the installed system go to the
  address where the machine answered, with the name as `HostKeyAlias`; and `fido2-token -L` lists
  one card twice, directly and through its smart card reader `pcsc://`, so one card received two
  requests, which the adapter now leaves out where a card is listed directly. The last cause is a
  real one for the owner's YubiKeys too, wherever `pcscd` runs.
- The wait for the endpoint names every new complaint of `ssh` once, as its last line.
- A window of `card-pinentry` ended at the first answer of any agent and so closed the windows of
  every other machine; an agent whose older `card-pinentry` confirms at once, as amaru's still does,
  would have closed every window at once. A window now stays until its caller stops it, and a
  confirmation counts only an answer without an error.
- The shell at the end of a deployment waited for the name of the host, which the installed system
  announces through multicast DNS only after a while; in one run of the gate it never resolved. It
  now goes to the address where the machine answered, as the endpoint does.

The next deploy from amaru, without a commit:

- The windows appear at amaru without any change to amaru. The command `cymenixos` of this tree,
  `nix run ~/.local/src/cymenixos#cymenixos`, runs the `card-pinentry` of this tree, which opens a
  window on the display of the account itself with `pinentry-gnome3`, which the command machine now
  declares, and asks amaru's own agent for none, so its older `card-pinentry`, which confirms every
  `GET_CONFIRMATION` at once, no longer matters. PINs and the passphrase still come through amaru's
  agent, as before.
- oro's `flake.lock` names cymenixos `abae625b`, and the deployment builds no flake with another
  input, so the artifacts of oro are built with this tree beforehand, with roots against the
  collection of garbage:
  `/tmp/claude-1000/-home-clemens--local-src-cymenixos/2a934a66-02eb-464e-8df3-f7fc6e7502cb/scratchpad/oro/`
  contains `generation`, `closure` and `image`. The deploy:
  `nix run ~/.local/src/cymenixos#cymenixos -- deploy oro <generation> --image <image> --closure
  <closure> --account clemens`, with the name `oro` and no IP address. Where those links are gone,
  `nix build --override-input cymenixos path:<this tree>` of `.#oro`, `.#oro.closure` and
  `.#oro.memory_image` in oro builds them again.
- The check `machine` of the flake of oro does not evaluate: the adapter `age` reads every secret
  at evaluation, which is an import from a derivation for the test secrets of the emulation.

## The last run of every gate, the night of 2026-12-15

Every gate of `docs/GATES.md` passed on the final tree, each built by itself: `bios_installation`,
`bios_installation_image`, `clippy`, `comment`, `core`, `deadnix`, `deploy_rehearsal`, `evaluation`,
`flash_protection`, `format`, `libreboot_installation`, `libreboot_installation_image`, `line`,
`machine`, `minimal`, `nixos_paths`, `readme`, `rust`, `rustfmt`, `statix`, `systemd`,
`usb_installation`, `usb_installation_image` and `word`. The flakes of oro and nani build their
generations with this tree. Nothing of it is committed, and nothing of it has met a real card.

## Rules the owner restated, with his words

- "ein switch braucht touch. aber nur einen" and "ich gebe eine pin ein und touche einmal": one PIN
  and one touch per operation; one touch covers every card operation for 15 seconds.
- "pinentrys kommen an jeder maschine. lokal und remote", "das gilt für commits, signs, decrypt,
  encrypt, alles. immer."
- "die karten sind da wo auch immer ich will und das hat in jedem szenario zu funktionieren."
- "es fällt erst raus sobald jemand das rennen gewonnen hat": a location without a card waits until
  the race is decided.
- "wieso zum fick musste ich keine passphrase eintippen": every unlock takes the typed passphrase.
- "warum is 43 immernoch da statt nur 250?": one declared address per machine in every stage.
- "C schonmal garnicht", no `unsafe` in our crates, no own CTAP implementation.
