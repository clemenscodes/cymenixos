# Deploy rehearsal

`emulation.deploy_rehearsal.gate`: the rehearsal of `cymenixos deploy` on two machines in QEMU,
as the owner deploys a real machine, so the deployment of that machine follows only a green
rehearsal. `machine_check` builds it from the configuration of a machine as its check
`deploy_rehearsal`. The two machines share one network, a socket of multicast of QEMU bound to the
loopback of the build, so multicast DNS works between them and nothing reaches the network of the
host.

The gate runs in one build, in this order:

- The installer of the old generation starts through its kernel with the blank disks of the
  target and the card of the target, and installs the old generation onto them, as `machine_check`
  installs a machine, until it reports `probe: installed`. Its store contains that generation and
  its closure, which the caller names in `installer_roots`.
- The target starts that old generation through OVMF with the measurements of a TPM of `swtpm`,
  its variables in `target_variables.fd`, so a `BootNext` that one start writes takes effect in
  the next, and an rtl8139 of QEMU as its network card, whose driver accepts the wake by magic
  packet a machine such as oro declares, which virtio and e1000 of QEMU refuse,
  its card and its hardware address on the network, and a reset restarts it in situ.
  The gate types the passphrase at the prompt of its console and waits for `cymenixos: activated`
  with a `progress_bound` of 20 seconds, a bound against a deadlock alone.
- The deployer starts through its kernel with its own card, from a disk whose store contains its
  generation and the new generation, its closure and its image in memory, registered in the
  database of its Nix, as on the machine of the owner. Its service `deployment` sets the address
  `10.0.2.2/24`, serves leases of DHCP with udhcpd of busybox, as the router of the owner does,
  waits until the name of the target resolves through multicast DNS, and runs the command
  `cymenixos` of its generation, `cymenixos deploy <host> --flake <flake> --account <account>`, in
  a login shell in a terminal of `script` on its serial console. Its flavor has the card stack of
  the machine of the owner: pcscd, the hardware token `yubikey`, the card `p11_kit` and the agent
  `gnupg`, so the command reaches its card through PKCS#11 and FIDO2.
- The deployment starts the system in memory on the target, enrolls the card of the deployer and
  the card of the target, which the system in memory forwards, sends the closure onto the disks of
  the target, installs, restarts the target and unlocks it through the endpoint of its unlocking.
  The gate waits for `cymenixos: deployment: installed`, then for the activation of the new
  generation, types `exit` into the shell the deployment opens there, and waits for every report
  of the probes of the target and for `deployer: deployment ended (status 0)`.
- After the installation, the deployer may ask exactly once for the passphrase and once for a
  touch, shows exactly one window that tells which card to touch, and never asks for a PIN; the
  gate counts the requests of its pinentry, its windows and the requests of a touch on its console,
  and no console may show the passphrase.

The pinentry of the deployer is the gate: it answers every request with the passphrase and
reports `pinentry: request` with the description of the request on the console, and every window
of a card, `MESSAGE`, as `pinentry: window` with its description, so no request
reaches a terminal. Like the prompter of a desktop, it shows one window at a time: a window stays
open until its caller stops it, and a request for a PIN while a window is open fails with
`pinentry: two windows at once`, which fails the gate. The one program the gate replaces is the build: `nom` on the deployer links
the generation, its closure and its image in memory that the build of the gate made, since the
build of a flake needs its inputs from the network. It names each by its name in the store and
joins the store directory at run time, as a build reports a path of the store, so the copy of the
program below `/usr/lib` names no path of the store and still links into the store. A machine runs one emulated card of canokey
alone, since its library retains one card per process of QEMU, so the second card of the
enrollment is the card plugged into the target.

Every console streams into the log of the gate with its name. The gate fails at once on the first
line of a console that its `error_reports` name, on a QEMU that ends before its time, and on a
report that does not arrive within its bound, and then shows the last lines of every console.

`arguments` yields the arguments of QEMU the gate composes, which its cases state.
`access_public_key` is the key of SSH of the deployer, which `machine_check` authorizes for the
account of the endpoint of the unlocking in every remote shell of the rehearsal.
