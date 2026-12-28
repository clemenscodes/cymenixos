# One system

A working note, not a decision. Every step below is done in the code; no machine runs it yet. The owner stated on 2026-12-15: "es gibt kein home publication. wir
haben keinen home manager. es gibt nur ein system", ".local/state/cymenixos gibts nicht",
".profile is ne frage der shell. und die lebt da wo das system das shell profile hindeklariert",
"services gibts auch nicht. jeder service hat seine config da wo der service seine normale XDG
config hat", and "wir haben keine profiles".

## What goes

- The generation of a home at `homes/<name>` of a flavor, its programs `activation` and its
  record `configuration.json`.
- The requests `cymenixos home activate` and `cymenixos home creation`, the use case `HomeCreation`, the
  use case `HomeTransition` and the phase `home_activation` as a step of its own.
- The directory `~/.local/state/cymenixos` with `environment`, `services` and `configuration.json`.
- The program directory of an account, already removed: the programs of every home are programs
  of the machine in `/usr/bin`.

## What comes

1. Every entry below the home of an account is an entry of the system: it is part of the
   `configuration.json` of the generation and in `/var/lib/cymenixos/configuration.json` like every
   entry of `/etc`, and a switch writes and removes it like them. An entry below a home names its
   account as its owner, and the activation writes it with the rights of that account, so root
   never follows a link an account written.
2. The variables of the sessions of an account are a file of the shell the account uses, at the
   path the adapter of that shell declares, such as the profile of zsh below `~/.config/zsh`.
   `/etc/profile` reads no home.
3. Every service of an account reads its configuration at its own XDG path. The services of an
   account are services of the system, declared by it, without a directory of services in a home.
4. Every invocation a role offers for a home, such as the keys of an agent, is an invocation of the
   system that runs with the rights of its account after the accounts exist.

## Order

1. The entries of every home become entries of the root composition, each with its owner.
2. The core entry and the documents of entries gain the owner, and the publication of an owned entry
   runs with the rights of its owner.
3. The session environment moves to the profile the shell adapter declares.
4. The services of the accounts read the generation, not a home.
5. The home generation, its requests, its use cases and its state directory go.
