# The reference of the tree

A person who reads `adapter = "fzf"` in the configuration of a machine sees neither what the
adapter does nor what it could set. The reference makes both visible: what every port and every
adapter of the tree offers, and for a machine what it uses. It is the first of two steps; the second
turns the fixed decisions of the adapters into settings, adapter by adapter, and the reference shows
where settings are missing.

## The record

`reference.json` is one value: a list of the nodes of the tree in its order.

- A node is a port or a scope with its `key`, such as `flavors.(flavor).session.shell.selection`,
  its `variant`, its `cardinality`, its `cost`, its `description`, the text of the `README.md`
  of its directory, its `settings` and its `adapters`.
- An adapter has its `name`, its `description`, the text of its `README.md`, its `settings`, its
  `dependencies`, the keys of the ports it needs, and its `receivers`, the keys of the ports it
  contributes to.
- A setting has its `path`, such as `machine.flake`, its `type` as text, such as `option of text`,
  `one of halt, continuation` or `list of host`, and its `default` as a value of JSON. A
  structure unfolds into its fields, so every leaf appears with its whole path.
- For a machine, a node also has its `instances`: every instance of the node, such as one for
  every flavor and every user, with its `entry_names`, such as `flavor: desktop`, its chosen
  `adapter`, and for every setting its effective `value` and its `origin`, `default` or
  `configuration`.

A setting has no description of its own yet; what it means is in the prose of the `README.md`. A
field `description` of every setting belongs to the second step.

## Its source

The concept `reference` below `src/core/module_system` describes the tree and the types with
`builtins` alone: it walks the tree with `builtins.genericClosure` and reads the `README.md` of
every node as a path of the source with `readFile`, so it imports nothing a build made. The
platform adds the values of a machine from the configuration it resolves anyway and the filling of
the settings, without a second evaluation. The generation contains `reference.json` beside
`flavors.json`, so the record changes exactly when the configuration changes. A setting names a
secret by its path and never contains it.

## The terminal

`cymenixos explain` is a request of the family `transition`. It reads `reference.json` of the
running generation, without the flake and without the network:

- `cymenixos explain` prints the roots `system`, `flavors` and `preferences` with the first sentence
  of each `README.md`.
- `cymenixos explain flavors.desktop.session.shell` prints the port with its `README.md`, its
  settings, its adapters one line each, and the adapter the machine uses for every instance.
- `cymenixos explain flavors.desktop.session.shell.selection fzf` prints the `README.md` of the
  adapter, every setting with its type, its default and the value of the machine with its origin,
  and its dependencies.

A key names an entry by its name, such as `desktop` or `clemens`, or by its placeholder. A key that
names no node ends with `error: cymenixos: explain: no node <key>` and names the closest key.
`--generation <path>` reads the record of another generation, such as a link `result`. The family
gains the port `reference_source` with an adapter for JSON; the use case resolves the key and
selects the node, and the presentation prints the lines.

## The page

The page is one static HTML file without a server and without the network: a search across the
keys, the names of the adapters and the texts of every `README.md`, the tree on its left and the
node on its right, as the terminal prints it. The page of a machine marks every value the machine
sets and filters for what the machine changes. `packages.<system>.reference` of CymenixOS is the
page of the offer alone; `cymenixos.lib.<system>.reference { directory; self; }` is the page of a
machine, which its flake offers as `packages.<system>.reference`, and the generation contains it
beside `reference.json`.

## The cases and the gates

- The cases of `reference` cover a port, an adapter, nested structures, the text of every type and
  a value a configuration sets against its default.
- A case requires a node of the record for every port and every adapter of the tree, each with a
  description that is not empty.
- The cases of the use case of `explain` resolve keys by names and by placeholders, refuse a key
  that names no node and select an adapter.
- A gate in QEMU, such as `boot`, checks that `cymenixos explain` of the kernel of its flavor prints
  the adapter `linux`.
- The page builds in the gate, and a check finds every key of the record in it.
