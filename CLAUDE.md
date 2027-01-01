# CymenixOS

## The first rule, above every other

**Every identifier says WHAT it is, never HOW it came to be.** Every identifier and every key of a
configuration contains a noun, the thing it names. A participle, an adjective or an adverb comes
only in front of the noun it qualifies, never alone. Where no noun fits, the name in the code is
wrong: rename the code. This is the first rule of Sous, and it binds the new tree of this
repository without exception.

## What this repository is

CymenixOS leaves NixOS for a module system of its own, built from ports and adapters, and is the
proof that the concept of Sous works. The repository has two trees.

| Tree | What it is |
|---|---|
| the new tree: `src`, `crates`, `nix` and `docs` | the module system and its domain, as `docs/ROADMAP.md` and `docs/ARCHITECTURE.md` state |
| the old tree: `modules`, `overlays` and the output `nixosModules` | the modules of NixOS that amaru, nexo, oro and nani use until each of them moves |

The old tree is exempt from the rules below until it goes. A fix there follows its own style.

## Permanent rules for every agent

- **Only the documents directly in `docs` bind**, never a file in one of its subdirectories. Read
  this file, every file directly in `docs`, and the `README.md` beside every module you touch,
  before you touch a single file. A plan under `docs/plans` is a working note: it decides nothing.
- **The rules of Sous bind the new tree, and `docs/STYLE.md` states them in full.** Every rule
  there binds literally, universally and everywhere, whatever section states it, and nothing is
  ever laid flat: not a directory, a port, its name, a setting, the namespace of the adapters nor a
  configuration. No document,
  gate or program of this repository reads a file of Sous or assumes a path of it: Sous need not
  be on the machine, and everything works the same without it.
- **The gates a change reaches are the gate, and `nix flake check` is never run.** They are the gates
  whose derivation the change alters, built side by side, and `evaluation`. Only their exit codes say
  whether the change is green. `docs/GATES.md` lists every gate. A new file reaches a gate only once
  `git add` has staged it, because a flake sees tracked files alone.
- **Design for the finished product, never for today.** A milestone is never a reason for a
  shortcut.
- **Nothing in the new tree knows systemd.** CymenixOS ships no adapter for systemd.
- **A decision of the owner remains valid.** It lives in `docs/ROADMAP.md` with its date. A finding
  against one goes to the owner as a proposal.
- **Every text a person reads is natural English**, and no text contains an em dash.
- **No commit names an assistant as its author or coauthor.**

## The old tree

`nix develop` enters the shell with `nil` and `alejandra`. The flake exposes
`nixosModules.x86_64-linux.default`, and every machine is built from its own flake: amaru, nexo,
oro and nani.
