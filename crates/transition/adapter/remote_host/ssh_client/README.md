# SSH client

The adapter `ssh_client` of the port `RemoteHost` of `transition_application`: the deployment over
SSH through the programs `ssh` and `tar` of the person who deploys, as root of the machine, without
a password, and every session ends once nothing answers for half a minute.

- The image arrives as the archive `memory.tar`, unpacked below `/run/cymenixos/deployment` on the
  running system, whose host key the known hosts of the person verify.
- The start loads the kernel, the initrd and the parameters of the image with its `kexec`, linked
  statically, and starts it a second later in the background, so the session returns first, its
  output on the console of the machine. It removes the file of the known hosts of the system in
  memory before, since every start of that system creates a host key of its own.
- The wait lasts until the running system no longer answers, at most two minutes, and then until the
  system in memory answers, at most ten minutes. Its host key lands in a file of its own below
  `cymenixos/deployment` in the temporary directory of the person, named by the host and the port,
  on its first answer, and every later session of the deployment verifies it.
- The closure is every path of `store-paths` of the closure and the closure itself, sent as one
  archive of `tar` to `/` of the system in memory, whose store then loads its `registration`.
- The installation sends the file of a key and the file of a passphrase with the mode 0600 below
  `/run/cymenixos/deployment` of the system in memory and runs `cymenixos install` there in a
  terminal of the session where `cymenixos deploy` runs in a terminal itself, which takes what the
  person types, such as the PIN of a card that signs the boot files, with the generation, the
  closure and a consent `--overwrite` for every serial.
- The restart runs `reboot` a second later in the background, so the session returns first, its
  output on the console, since a file it kept open would keep the root of the system in memory busy
  while it stops.

Every step reports on the standard error once it is done, such as `cymenixos: deployment: closure
sent (41s)`, with the seconds it took, so a person sees how far a deployment has come.
