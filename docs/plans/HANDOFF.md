# Handoff of the oro redeploy, 2026-12-14 to 2026-12-15

This is a working note. It decides nothing; the documents directly in `docs` bind. It lists what
went badly wrong while oro was redeployed, what was fixed, and what is still broken, so that the
next session starts from the truth and not from a summary that sounds better than it was.

## Where oro stands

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

A deploy that runs from start to end without a hand on it has **not** been shown yet.

## Disasters of this session

Each of these reached the owner's real machine or the owner's cards. None of them may happen again.

1. **The unlock after a deploy's restart opened the disks without the passphrase.** It took the
   passphrase from `passphrase.age`, so anyone with a card and its cached PIN opened the disks of a
   powered-off machine without knowing anything. Reverted; the case
   `the_unlocking_after_the_restart_asks_the_owner_for_the_passphrase` holds it. Every unlock takes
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
   2 of 3 PIV tries. The race also logs in every card of a place with one PIN, so cards with
   different PINs lose tries.
6. **Agents broke the tree while the owner waited.** A half CTAP implementation, a foreground gate
   of 30 minutes chained behind edits, and edits during frozen builds blocked deploys again and
   again. All agents were stopped; nobody else edits the tree during a live deploy.
7. **I killed the control master of the system in memory** to unblock a waiting place, which broke
   the running deploy, and I restarted oro without warning while the owner worked on it.
8. **The touch policy of the PIV age keys was `ALWAYS`**, so every secret wanted its own touch. Both
   cards got a new P-256 key with `CACHED` in slot 82 (the old keys are deleted); every secret of
   oro and nani is resealed for the new recipients `age1yubikey1qw9z6tale…zejv2` and
   `age1yubikey1qv8lc5kx…dp6elt`, and oro's also for its two one-touch X25519 recipients.

## Fixed in this tree, verified on the real machine

- Sessions to the system in memory and the installation run without a terminal (`-t` made dropbear
  lose its pty and every command end silently with status 1).
- The installation has its own ssh connection with every forwarding, so no older control master
  keeps stale forwardings; the closure socket arrives.
- The preparation sends only the paths the system in memory lacks, over stdin.
- An older system in memory leaves a store an aborted installation joined before it imports; the
  installation leaves the joined store lazily; the closing of a ZFS pool waits a bounded time for a
  pool a program that just ended still holds.
- The public key file of a host with dots in its address keeps its full name.
- A collection of cards ends once every declared card answered (it waited forever for a place
  without a card); a card whose FIDO2 touch ran out is asked again.
- The boot files are signed only when their signature no longer matches their content, and every
  card plugged in at a place races with its own signing key under one PIN.
- The unlock endpoint's host key is unsealed through a link named `tpm2` (the multi-call program
  printed its tool list), so dropbear comes up at the start.
- Both wifi passphrases of oro were left out of the reseal because they share the name
  `passphrase.age`; they are resealed now.

## Still broken or missing

1. **Every card request needs a pinentry**, also a touch without a PIN (FIDO2): it names its
   purpose and whether one card (race) or every card (collection, naming the cards still missing)
   must be touched, updates after each touch and closes when done. The owner cannot see a
   blinking card.
2. **A wrong PIN must be asked again** with the remaining tries, and a place must never log in a
   second card with a PIN the first card refused.
3. **The losing FIDO2 card keeps blinking** up to 30 seconds after the race is decided;
   `fido2-assert` cannot be cancelled from outside. The owner has not decided whether this needs
   new FIDO2 code; no own CTAP and no C.
4. **The deploy reads the user's ssh configuration** and inherits its `RemoteForward` lines; its
   sessions must not.
5. **amaru's `known_hosts` names oro at .43**; it must name the declared address .250.
6. **A switch needs one PIN and one touch at most.** The touch of the start is removed from the
   keyring at the start's completion, so a switch decrypts through the cards; with the `CACHED`
   keys that is one touch, but it was not proven end to end with `cymenixos switch --host`.
7. **`cymenixos switch <generation> --host <host>`** exists and forwards only live sockets, but has
   not finished one real run.
8. **The start at oro itself cannot reach the cards at amaru**; only `cymenixos unlock` from amaru
   works. The owner's rule: the cards are wherever he wants them, in every scenario.
9. **nani** has resealed secrets but no deploy yet.
10. **The FIDO2 race places of a deploy include stale places** (`oro` through an old forwarded
    socket); a place must only exist while it answers.
11. **The `machine` and `deploy_rehearsal` gates** were not run on this tree; only the evaluation
    and the Rust tests ran.

## Rules the owner restated, with his words

- "ein switch braucht touch. aber nur einen" and "ich gebe eine pin ein und touche einmal": one PIN
  and one touch per operation; one touch covers every card operation for 15 seconds.
- "pinentrys kommen an jeder maschine. lokal und remote", "das gilt für commits, signs, decrypt,
  encrypt, alles. immer."
- "die karten sind da wo auch immer ich will und das hat in jedem szenario zu funktionieren."
- "es fällt erst raus sobald jemand das rennen gewonnen hat": a place without a card waits until
  the race is decided.
- "wieso zum fick musste ich keine passphrase eintippen": every unlock takes the typed passphrase.
- "warum is 43 immernoch da statt nur 250?": one declared address per machine in every stage.
- "C schonmal garnicht", no `unsafe` in our crates, no own CTAP implementation.
