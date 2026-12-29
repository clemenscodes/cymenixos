# SSH client

The adapter `ssh_client` of the port `RemoteHost` of `transition_application`: the deployment over
SSH through the programs `ssh` and `tar` of the account that deploys, without a password, and every
session ends once nothing answers for half a minute. Every method is a single step or a single
probe: the application waits, repeats and gives up. It reaches the running system as its
`source_account`, `root` by default, and as any other account it runs every command that needs root
there, the unpacking of the image, the seed, the import of the start program and the start, through
`sudo -n`, so a machine whose SSH admits no root, such as one of CymenixOS, is deployed through its
account. The system in memory and the endpoint of the unlocking admit root alone, and every session
there is root.

No session reads a file of the configuration of SSH: every session runs with `-F none`, and of `ssh
-G -p <port> <host>`, which the adapter asks once per host, it retains only where the host is and
how it is trusted, its `hostname`, `hostkeyalias`, `addressfamily`, `identityfile`,
`identitiesonly`, `identityagent`, `certificatefile`, `proxyjump`, `proxycommand`,
`userknownhostsfile`, `globalknownhostsfile` and `stricthostkeychecking`, each after the options of
the adapter, which so win. A `RemoteForward` of the configuration of the account, such as the
forwarding of its agent into `/run/user/<id>` of a machine, never reaches a session of a deployment,
where the system in memory lacks that directory and `ExitOnForwardFailure=yes` would end the
session. Where `ssh -G` fails, the session reads the configuration itself and `ssh` names its error.

- The presence of an image asks the host once as root for the file
  `/run/cymenixos/current_generation`, with known hosts of its own that accept the key of the first
  answer. Where that file names the generation of the file `generation` beside `memory.tar`, the
  system of that image runs there, such as one an earlier deployment started or one a stick of
  `platform.memory_stick` booted, and the deployment continues there with those known hosts,
  without a new image. The adapter then scans the keys of that host once, which notes the address
  where it answers, since its name may be gone after the restart; where no scan answers, it says so
  and reaches the endpoint by the name alone. Where another generation answers, an older system in
  memory runs there, and every session to the running system is root with those known hosts, so the
  new image starts from it. Where root does not answer, as on a machine whose SSH admits no root,
  the image is absent and the deployment starts from the running system as its account.
- A copy, such as the work tree of a flake with its `.git`, arrives as an archive of `tar` of its
  directory with its numeric owners, unpacked below `/run/cymenixos/deployment/copies` of the system
  in memory, and the installation receives it with `--copy <that directory>:<its path on the
  client>`.
- Before the start, the deployment reads the event log of the firmware of the running system from
  securityfs, where it has a TPM, and the installation sends it to
  `/run/cymenixos/deployment/firmware_measurements`, so the measurement of the bootloader predicts
  the start of the machine even where a start through kexec lost that log.
- The image arrives as the archive `memory.tar`, unpacked below `/run/cymenixos/deployment` on the
  running system, whose host key the known hosts of the account verify.
- The start runs the program `memory-start` that the file `start` beside `memory.tar` names. It
  first sends the closure of that program, which `start-closure` beside it describes, with
  `nix-store --export` on the client and `nix-store --import` as root on the running system, so a
  machine whose own generation is older runs it all the same. It forwards the socket of pcscd and
  the agent of GnuPG of the account below `/tmp/cymenixos-deployment-<port>` of the running system
  and names them in `PCSCLITE_CSOCK_NAME` and `CARD_AGENT_SOCKET`, so the card of the owner signs
  the kernel of the system in memory under Secure Boot, in a session with a terminal. The program
  writes the system in memory where the firmware starts it once through `BootNext` and restarts the
  machine through its init, or, without EFI variables, loads it with `kexec` and restarts through
  the init as well, whose stop starts the loaded kernel, as the README of the part `memory_start`
  of the platform states. It removes the file of the known hosts of the system in memory before.
  Before the start it creates a host key of ed25519 for the system in memory with `ssh-keygen`,
  appends the private key to the seed of the image as an archive of its own, at the file that
  `host-key-path` beside `memory.tar` names, removes both files of the key on the client at once,
  and writes the public key as the one known host of the system in memory, under the name that
  `host-name` beside `memory.tar` names, such as `oro.local`, with the port where it is not 22.
- The probe of the running system asks `ssh-keyscan` alone for the host key of ed25519, which needs
  no login and so no touch of a card, over one connection, since dropbear limits connections without
  a login. `ssh-keyscan` reads no configuration of ssh, so the adapter first resolves the host once
  through `ssh -G -p <port> <host>`, its `hostname`, its `port` and its `addressfamily`, resolves
  that host name to its addresses of that family, and asks `ssh-keyscan` at each address in turn, as
  `ssh` tries them, until one answers with a key; the address that answered goes first in every
  later scan. So an alias of the configuration of the account, such as `oro` with `HostName
  192.168.178.250`, or a name such as `oro.local` whose address of IPv6 no sshd answers, reaches the
  same machine as every session of `ssh`, which retains the alias, and an error names every address
  and port it scanned. Before the start it retains the host key of the running system in a file
  below `cymenixos/deployment`. The source is present while the host shows that key. The probe of
  the system in memory logs in to it under the name it announces through multicast DNS, never at the
  address of the running system, since its lease may give it another one, and admits it only with
  the host key it seeded, so a machine that announces the same name with another key is refused, and
  an error names the last answer of `ssh`. Every later session of the deployment reaches the system
  in memory under that name and verifies it against that file alone, below `cymenixos/deployment` in
  the temporary directory of the account, named by the host and the port, never against the global
  known hosts, where the address of the machine names the host key of its running system. A system
  in memory that already runs, which the presence of an image finds, is reached at the address of
  the machine with the known hosts of that presence.
- The probe of the endpoint scans the keys of the host first: while the host still shows the key of
  the system in memory, no session starts, since known hosts that accept a new key would store that
  one and refuse the endpoint afterwards. Then it reads the challenge and returns the complaint of
  `ssh` where it has none, and the probe of the admission logs in to the installed system as the
  `source_account` with the known hosts of the account, where the shell then opens an interactive
  session. The start announces no name through multicast DNS, so where the name of the host no
  longer resolves, every session to the endpoint, to the installed system and to the running system
  goes to the address where the machine answered the scan of its keys, with `HostKeyAlias` of the
  name, so its key is still checked under the name.
- The preparation is the generation, the closures of its `storage.json` and its `cymenixos`, and the
  closure directory with its `store-paths` and `registration`, sent as one archive of `tar` to `/`
  of the system in memory. Since the system in memory retains nothing in its store and its start
  mounts the store read only, `tar` unpacks it in a namespace of mounts of its own, where the store
  is mounted writable again, as Nix itself writes its store.
- The installation serves the closure from a unix socket beside the known hosts of the host, which
  the session forwards to `/run/cymenixos/deployment/closure.socket` of the system in memory and
  names in `--closure-socket`. The installation writes the paths it lacks, one on a line, and an
  empty line; the server refuses any path that is not in `store-paths` of the closure and answers
  with one archive of `tar` of exactly those paths, with a line of progress every ten seconds on
  standard error: the gigabytes sent and the rate. The server ends with the session.
- The installation sends the file of a key and the file of a passphrase with the mode 0600 below
  `/run/cymenixos/deployment` of the system in memory, or the keys `deploy` derived with the cards
  of the account, written through the standard input of the session into the same file without a
  file on the client, and runs `cymenixos install` there in a
  terminal of the session where `cymenixos deploy` runs in a terminal itself, which takes what the
  owner types, such as the PIN of a card that signs the boot files, with the generation, the
  closure and a consent `--overwrite` for every serial. Where the socket of pcscd of the account
  exists, `PCSCLITE_CSOCK_NAME` or else `/run/pcscd/pcscd.comm`, the session forwards it to
  `/run/cymenixos/deployment/card.socket` of the system in memory and the installation names that
  socket in `PCSCLITE_CSOCK_NAME`, so a provision of the machine decrypts its key with the card in
  the hands of the owner, as a signature of git on a machine afar uses the card of its client.
  The card never leaves the owner, and the
  forwarding ends with the connection to the system in memory, which the restart ends. Beside it,
  the session forwards every card of the owner and the agent of each, found below the
  `XDG_RUNTIME_DIR` of the account: the agent of GnuPG of the account `gnupg/S.gpg-agent`, and for
  every machine below `p11-kit-remote` its socket of p11-kit `p11-kit-remote/<machine>/pkcs11` and
  its agent `gnupg-remote/<machine>/S.gpg-agent`, each that is a socket, to the same path below
  `/run/user/0` of the system in memory, after it created their directories there and removed what
  an earlier session left, and the installation receives `XDG_RUNTIME_DIR=/run/user/0`, so a
  provision and the signature of the boot race every card of every machine of the owner, each
  asking for its PIN on the machine of its card.
- Once the system in memory answers, the cards plugged into it join the race of the cards of the
  client: the adapter adds to the session of the system in memory, through `ssh -O forward -L`, the
  socket `/run/user/0/p11-kit/pkcs11` of its server of the card, which the card `p11_kit` runs there
  as a service of the machine, at `p11-kit-remote/<host>/pkcs11` below the `XDG_RUNTIME_DIR` of the
  account, a directory of mode 0700 it creates and whose old socket it removes, and which it removes
  with that socket once it restarts or powers off the system in memory, so the decryption of PKCS#11
  reaches that card as `the card in <host>`, exactly as a card that a running machine forwards. It
  yields the route of that session, `ssh` with the options of the session of the system in memory,
  its control socket and its known hosts, and `root@<host>`, through which the reader of FIDO2 runs
  its request on that host. The installation forwards no card of the host it installs back to that
  host. Where the agent of GnuPG of the account answers at `gnupg/S.gpg-agent`, the PIN of such a
  card reaches the owner where the deployment runs: the adapter links
  `gnupg-remote/<host>/S.gpg-agent` to that agent, so the decryption asks it for the PIV PIN of the
  card in that host, and forwards the agent to `/run/cymenixos/deployment/card-agent.socket` of the
  system in memory through `ssh -O forward -R`, and the route runs every request with
  `CARD_AGENT_SOCKET` set to that socket, so the pinentry there asks it for the FIDO2 PIN.
- The restart runs `reboot` a second later in the background, so the session returns first, its
  output on the console, since a file it retained open would retain the root of the system in memory
  busy while it stops.

Every session of a step that runs a program afar, the unpacking of the image, the seed, the import
of the start program, the start, the closure, the installation, an admission and every other
command, relays the standard output and the standard error of that program to those of the
deployment while it runs, through the part `output_relay`, and retains their last forty lines, so a
program that fails afar, such as `cymenixos install`, names in the error of the deployment its
status and those lines, even where its output never reached a terminal.

A switch of another machine copies the generation with `nix copy --to ssh-ng://<account>@<host>`,
whose sessions take the options of the switch through `NIX_SSHOPTS`, so only the paths the host
lacks travel. The switch itself runs in a connection of its own, without the shared connection, with
`ExitOnForwardFailure=yes` and `StreamLocalBindUnlink=yes`, and admits the host only with the key
the known hosts of the account state under the name of the host, through
`StrictHostKeyChecking=yes`, `HostKeyAlias=<host>` and `CheckHostIP=no`, so a stale entry of its
address never decides. It first creates, on the host, the directory of every socket it forwards
below `/run/user/<identifier>` of the account and reads that directory, then forwards with `-R` the
agent `gnupg/S.gpg-agent` of the account to `gnupg-remote/<machine>/S.gpg-agent` there, the socket
`p11-kit/pkcs11` of its server of the cards to `p11-kit-remote/<machine>/pkcs11`, where `<machine>`
is the name in `/etc/hostname` here, and every socket below `p11-kit-remote` and `gnupg-remote` here
under its own path, except those of the host itself, each only where a connection to it succeeds
right now, so a socket a former session or deployment left behind never reaches the host, whose race
would otherwise ask a card that is gone. It asks for no terminal, so every PIN reaches the owner
through pinentry, and relays the output of `cymenixos switch` on the host while it runs.

Every transfer reports on the standard error once it is done, such as `cymenixos: deployment:
closure sent (41s)`, with the seconds it took, so an account sees how far a deployment has come.

Every session of a host shares one connection through `ControlMaster`, one socket for the running
system and one for the system in memory below `cymenixos/deployment`, so a card that guards the key
of the account asks for one touch for each system instead of one for every session.

For an unlock from afar, it reads the challenge of the initramfs of the machine with `cat
/run/cymenixos/unlocking.challenge` in one session, and sends the line of the derived keys to
`/bin/unlock` of the endpoint in another, both as the sessions of the running system, whose
known hosts are those of the account. An admission of keys runs `cymenixos accept` on the running
system as its account, through `sudo -n` for an account beside root, and writes the keys to its
standard input, so no key lands in a file, and a removal of keys runs `cymenixos discard` alike. The
digest of the firmware is the output of the measurement of the enrollment, which the client sends to
the standard input of `sh -s <image>` on the machine, so a machine measures with the script of the
generation the request names.
