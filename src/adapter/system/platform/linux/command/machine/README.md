# Command machine

The files of the configuration whose adapters compose the command `cymenixos` that the flake offers as
`packages.<system>.cymenixos`, for an account on a host without a generation of CymenixOS, such as a
host of NixOS from which the account deploys, unlocks, wakes or seals. Its root is
`default.nix`, a configuration in the form of a machine flake, which `configuration` of the platform
resolves, so no code of the platform selects an adapter. The platform assembles it like any machine and takes its `command`, so every program and every variable of that command
comes from an adapter: the hardware token `yubikey` hands it `age`, its plugin, its module of
PKCS#11 and the client module of p11-kit for a card forwarded from another machine, and the agent
of keys `gnupg` its pinentry in `PINENTRY_PROGRAM`, which every request of the command that needs a
passphrase or the PIN of a card runs, and which asks the agent of GnuPG of the account that runs the
command, on this host and on every host whose agent is forwarded here.

Its one flavor `command` states the ports a flavor needs, the kernel, the initramfs, the init
`shell`, which reads the channel `root`, and the userland `gnu` the init composes the root with, and of `system` only the accounts, since
nothing of it starts: one account, `owner`, whose preferences choose `gnupg` as the agent of keys,
since an agent of keys belongs to an account. The pinentry finds the account by the account that
runs the command, never by that name. It chooses no privilege elevation: only a transition of the machine that runs the command
elevates, and a machine of CymenixOS runs the command of its own generation, which its adapter of
the elevation completes. An account with another card states that card in a machine of its own and
runs the `command` of that machine.
