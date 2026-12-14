# SSH client

The adapter `ssh_client` of the port `RemoteHost` of `transition_application`: the deployment over
SSH through the programs `ssh` and `tar` of the account that deploys, without a password, and every
session ends once nothing answers for half a minute. It reaches the running system as its
`source_account`, `root` by default, and as any other account it runs every command that needs root
there, the unpacking of the image, the seed, the import of the start program and the start,
through `sudo -n`, so a machine whose
SSH admits no root, such as one of CymenixOS, is deployed through its account. The system in memory
and the endpoint of the unlocking admit root alone, and every session there is root.

- The presence of an image asks the host once as root for the link `/run/cymenixos/generation`,
  with known hosts of its own that accept the key of the first answer. Where that link names the
  generation of the file `generation` beside `memory.tar`, the system of that image runs there,
  such as one an earlier deployment started or one a stick of `platform.memory_stick` booted, and
  the deployment continues there with those known hosts, without a new image. Where another
  generation answers, an older system in memory runs there, and every session to the running
  system is root with those known hosts, so the new image starts from it. Where root does not
  answer, as on a machine whose SSH admits no root, the image is absent and the deployment starts
  from the running system as its account.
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
  places the system in memory where the firmware starts it once through `BootNext` and restarts the
  machine through its init, or, without EFI variables, loads it with `kexec` and restarts through
  the init as well, whose stop starts the loaded kernel, as the README of the part `memory_start`
  of the platform states. It removes the file of the known hosts of the system in memory before,
  since every start of that system creates a host key of its own.
- The wait asks `ssh-keyscan` alone for the host key of ed25519, which needs no login and so no
  touch of a card, over one connection, since dropbear limits connections without a login. Before
  the start it keeps the host key of the running system, after up to three attempts, in a file
  below `cymenixos/deployment`. It waits until the host shows another key or none, at most two
  minutes, or else reports that the running system never stopped, and then until the host shows a key
  again, at most ten minutes. One session
  then logs into the system in memory, whose host key lands in a file of its own below
  `cymenixos/deployment` in the temporary directory of the account, named by the host and the port,
  and every later session of the deployment verifies it against that file alone, never against the
  global known hosts, where the address of the machine names the host key of its running system.
- The closure is sent with a line of progress every ten seconds on standard error: the gigabytes
  sent of the `total-nar-size` of the closure, the rate and the minutes left.
- After the unlock, the shell waits up to five minutes until the running system admits the
  `source_account` with the known hosts of the account, then opens an interactive session there.
- After the restart, the deployment waits for the endpoint of the unlocking up to fifteen
  minutes, reading its challenge every two seconds, and reports the error of the last attempt
  where none answers.
- The closure is every path of `store-paths` of the closure and the closure itself, sent as one
  archive of `tar` to `/` of the system in memory, whose store then loads its `registration`.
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
- The restart runs `reboot` a second later in the background, so the session returns first, its
  output on the console, since a file it kept open would keep the root of the system in memory busy
  while it stops.

Every step reports on the standard error once it is done, such as `cymenixos: deployment: closure
sent (41s)`, with the seconds it took, so an account sees how far a deployment has come.

Every session of a host shares one connection through `ControlMaster`, one socket for the running
system and one for the system in memory below `cymenixos/deployment`, so a card that guards the key
of the account asks for one touch for each system instead of one for every session.

For an unlock from afar, it reads the challenge of the initramfs of the machine with `cat
/run/cymenixos/unlocking.challenge` in one session, and sends the line of the derived keys to
`/bin/unlock` of the endpoint in another, both as the sessions of the running system, whose
known hosts are those of the account. An admission of keys runs `cymenixos accept` on the running
system as its account, through `sudo -n` for an account beside root, and writes the keys to its
standard input, so no key lands in a file. It reads the sealed keys of the files of
secrets with `ls -1` of `/etc/cymenixos/sealings` of the initramfs, where that directory exists,
and `cat` of each, refuses a name of other characters than letters, digits, `_` and `-`, and
copies each into `$XDG_RUNTIME_DIR/cymenixos/sealings` of the client, a directory of mode `0700`,
whose files contain only what the cards seal.
