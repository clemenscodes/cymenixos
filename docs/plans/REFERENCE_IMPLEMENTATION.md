# The reference of the tree: the plan of its implementation

This plan builds what `docs/plans/REFERENCE.md` designs, in ten tasks. Every task ends green: the
cases it adds fail first, its code makes them pass, and the gate it names exits with 0. A task is
committed on its own, signed by the card of the owner.

**Goal:** a record of every port and adapter of the tree with the values of a machine, read by
`cymenixos explain` and by a page.

**Architecture:** the tree has the text of the `README.md` of every node; the concept
`reference` of the module system describes the tree and the instances of a machine as plain data;
the platform writes it as `reference.json` into the generation and fills a page from it; the family
`transition` reads it through the port `reference_source`.

**Tech stack:** Nix with `builtins` in the core, the packages of the platform outside it, Rust in
the family `transition`, one HTML file with its script in `foreign_code`.

## Global constraints

- `docs/STYLE.md` binds every file: names are nouns, no abbreviation, no comment in Nix, shell or
  Rust, no recursion in the core, `genericClosure` for every walk, one struct, enum or trait per
  `mod.rs`, `try_` for every function that returns a `Result`, no `unwrap`, `expect`, `.ok()` or
  wildcard.
- Every line `cymenixos` prints starts with `cymenixos:`, the prose of a `README.md` as well.
- No import from derivation: the record reads the sources with `readFile` alone.
- The gate is every check whose derivation the change alters, built side by side, and `evaluation`, as
  `docs/GATES.md` states; only exit code 0 says green.
- Cargo and QEMU never run by hand in the repository; the gates `rust`, `clippy` and `rustfmt` run
  the crates, and rustfmt of the set of packages formats a file.
- A new file reaches the gate only once `git add` staged it.

## Task 1: the tree has the text of every README

**Files:**
- Modify: `src/adapter/platform/tree/default.nix`, `src/core/module_system/tree/default.nix`
- Modify: `src/core/module_system/tree/tests/default.nix`,
  `src/core/module_system/tree/tests/fixture/default.nix`
- Modify: `src/core/module_system/tree/README.md`, `src/adapter/platform/tree/README.md`

**Interfaces:**
- Produces: every node of `tree.nodes` has `description`, the text of the `README.md` of its
  directory or `null`, and every adapter of `node.adapters` has `description` beside its
  declaration.

Steps:

1. In the fixture, `directory` takes a description: `directory = declaration: children: {
   inherit declaration children; description = null; };` and a helper
   `described = text: value: value // { description = text; };`. Wrap the directory of the port
   `system/startup/bootloader` with `described "The bootloader."` and its adapter `grub` with
   `described "GRUB."`.
2. Add the case:

   ```nix
   {
     name = "a node and its adapters have the text of their README";
     outcome = {
       port = fixture.tree.nodes."system/startup/bootloader".description;
       adapter = fixture.tree.nodes."system/startup/bootloader".adapters.grub.description;
       scope = fixture.tree.nodes."system/startup".description;
     };
     expectation = {
       port = "The bootloader.";
       adapter = "GRUB.";
       scope = null;
     };
   }
   ```

3. Run `nix build --no-link .#checks.x86_64-linux.evaluation`: it fails on the missing attribute.
4. In `src/core/module_system/tree/default.nix`, `node` gains
   `description = item.directory.description;` and `adapter_declarations` yields
   `children.${name}.declaration // { inherit (children.${name}) description; }`.
5. In `src/adapter/platform/tree/default.nix`, `directory_value` gains `description`:

   ```nix
   readme_path = item: location (head (declaration_sources item.path)) item.path + "/README.md";
   readme_presence = item: declaration_sources item.path != [ ] && pathExists (readme_path item);
   description = item: if readme_presence item then readFile (readme_path item) else null;
   ```

   with `readFile` inherited from `builtins`, and `directory_value` states
   `description = description item;`.
6. The evaluation gate passes. The READMEs of both trees name the new attribute.
7. Commit: `feat(tree): every node and adapter has the text of its README`.

## Task 2: the concept reference describes the offer

**Files:**
- Create: `src/core/module_system/reference/default.nix`, `README.md`,
  `tests/default.nix`
- Modify: `src/core/module_system/default.nix`, `src/core/module_system/README.md`

**Interfaces:**
- Consumes: `tree.nodes` with `description` (task 1), `filling`, `type`, `table`.
- Produces: `module_system.reference.type_text type`, a text;
  `module_system.reference.setting_records structure`, a list of
  `{ path = [ text ]; type = text; default = value or null; required = boolean; }`;
  `module_system.reference.offer tree`, a list of node records
  `{ key; path; variant; cardinality; cost; description; settings; adapters; }` in the order of
  their paths, an adapter record `{ name; description; settings; dependencies; receivers; }`.

Steps:

1. Write the cases first, against the fixture tree of task 1:

   ```nix
   [
     {
       name = "a type reads as text, nested types from the outside in";
       outcome = map reference.type_text [
         type.text
         (type.option type.text)
         (type.list (type.option type.integer))
         (type.enumeration [ "halt" "continuation" ])
         (structure "host" { })
         (type.map (structure "host" { }))
       ];
       expectation = [
         "text"
         "option of text"
         "list of option of integer"
         "one of halt, continuation"
         "host"
         "map of host"
       ];
     }
     {
       name = "a structure unfolds into its leaves with their defaults";
       outcome = reference.setting_records (structure "package manager" {
         included_files = structure.list_field type.text;
         machine = field (structure "machine" {
           flake = field (type.option type.text) { default = null; };
           name = field type.text { };
         }) { default = { }; };
       });
       expectation = [
         { path = [ "included_files" ]; type = "list of text"; default = [ ]; required = false; }
         { path = [ "machine" "flake" ]; type = "option of text"; default = null; required = false; }
         { path = [ "machine" "name" ]; type = "text"; default = null; required = true; }
       ];
     }
     {
       name = "the offer names every port with its adapters and their settings";
       outcome =
         let
           bootloader = head (filter (node: node.key == "system.startup.bootloader")
             (reference.offer fixture.tree));
         in
         {
           inherit (bootloader) variant cardinality cost description;
           settings = map (setting: setting.path) bootloader.settings;
           adapters = map (adapter: adapter.name) bootloader.adapters;
           receivers = (head bootloader.adapters).receivers;
         };
       expectation = {
         variant = "port";
         cardinality = "optional";
         cost = "migration";
         description = "The bootloader.";
         settings = [ [ "menu_timeout" ] ];
         adapters = [ "grub" ];
         receivers = [ "flavors.(flavor).startup.init" ];
       };
     }
   ]
   ```

2. Run the evaluation gate: it fails, the concept does not exist.
3. Implement `default.nix` with `{ filling, table, type }:`:
   - `type_text` walks the chain of `element` with `genericClosure`, each item
     `{ key = toString depth; depth; type; }`, and joins the words of the chain: `list` reads
     `list of`, `map` reads `map of`, `option` reads `option of`, `enumeration` reads
     `one of ` and its names joined by `, `, `structure` reads its `name`, `adapter`,
     `collection` and `reception` read their variant and the key of their port, every other
     variant reads itself.
   - `setting_records` walks the fields of a structure with `genericClosure`, each item
     `{ key = concatStringsSep "." path; path; field; }`; a field whose type is a structure
     yields its fields as children; a leaf becomes a record whose `default` is the value at its
     path in `filling { type = structure; value = { }; }` where every field above it has a
     default, `null` otherwise, and whose `required` is `!(field ? default)` where no field
     above it supplies one.
   - `offer` maps the nodes of the tree sorted by `path` to node records; `cardinality` reads the
     name of the cardinality of the port, `cost` the name of its adapter cost, `settings` the
     records of `port.settings`, and every adapter of `node.adapters` sorted by name becomes an
     adapter record whose `dependencies` and `receivers` are the keys of the ports they name.
4. The evaluation gate passes; `module_system` exports `reference`; the README of the concept
   states every function as above.
5. Commit: `feat(reference): the module system describes the offer of its tree`.

## Task 3: the concept reference describes a machine

**Files:**
- Modify: `src/core/module_system/reference/default.nix`, `README.md`, `tests/default.nix`

**Interfaces:**
- Consumes: the instances of `configuration_check`, each with `path`, `entry_names`, `port`,
  `adapter`, `node` and `settings`.
- Produces: `module_system.reference.machine { tree; instances; }`, the offer where every node
  record has `instances`, a list of
  `{ entry_names; adapter; values = [ { path; owner; value; origin; } ]; }`, `owner` `port` or
  `adapter`, `origin` `default` where the value equals the default of its record and
  `configuration` otherwise.

Steps:

1. Write the case: an instance of the bootloader of the fixture with `node.menu_timeout = 9` and
   one with `node.menu_timeout = 5` yields the origins `configuration` and `default`, and both
   have `adapter = "grub"`.
2. Run the evaluation gate: it fails.
3. Implement `machine`: it groups the instances by the key of their port with `groupBy`, and every
   node record of `offer` gains the records of its group; a value is the value at the path of its
   setting record in `node` for the settings of the port and in `settings` for those of the
   adapter.
4. The evaluation gate passes; the README states `machine`.
5. Commit: `feat(reference): the module system describes the instances of a machine`.

## Task 4: every generation contains reference.json

**Files:**
- Modify: `src/adapter/platform/linux/default.nix`, `src/adapter/platform/linux/README.md`
- Modify: `src/adapter/platform/linux/tests/default.nix`

**Interfaces:**
- Consumes: `module_system.reference.machine` (task 3).
- Produces: `generation/reference.json`, the JSON of `reference.machine`; `machine_value` returns
  `reference`, the same value, beside `generation`.

Steps:

1. Write the cases in the tests of the platform: the record of the machine of the fixture of the
   platform names the key `flavors.(flavor).startup.kernel` with an instance whose `adapter` is
   `linux`; and every node of `reference.offer tree` has a `description` that is not `null`
   and not empty, with every adapter, so a directory without its README is a failing case that
   names its key.
2. Run the evaluation gate: it fails.
3. In `machine_value`, `reference = core.module_system.reference.machine { inherit tree;
   inherit (outcome.configuration_check) instances; };`, `reference_record = writeText
   "reference.json" (toJSON reference);` and `generation_entries` gains
   `{ name = "reference.json"; path = reference_record; }` beside `flavors.json`.
4. The evaluation gate passes; the README of the platform names the file.
5. Run the whole gate, since every generation changes.
6. Commit: `feat(platform): every generation contains the reference of its machine`.

## Task 5: the page

**Files:**
- Create: `src/adapter/platform/linux/reference_page/default.nix`, `README.md`,
  `tests/default.nix`, `foreign_code/reference.html`
- Modify: `src/adapter/platform/linux/default.nix`, `flake.nix`, `nix/flake/packages`

**Interfaces:**
- Consumes: a record of `reference.offer` or `reference.machine`.
- Produces: `platform.reference_page record`, a derivation of one file `reference.html`;
  `lib.<system>.reference { directory; self; }`, the page of a machine; the flake output
  `packages.<system>.reference`, the page of the offer; the generation contains
  `reference.html` beside `reference.json`.

Steps:

1. `foreign_code/reference.html` is the page: a field of search, the tree of the keys on the left,
   the node on the right with its description, its settings as a table of path, type and default,
   its adapters, and for a machine every instance with its values, a value of the origin
   `configuration` marked, and a switch that shows only the nodes with such a value. Its record is
   the text `@reference@` inside `<script type="application/json" id="reference">`, which its
   script reads.
2. Write the case: the text of the page of the fixture record contains every key of the record
   and no `@reference@`. The page is a `writeText`, so its `text` reads without a build.
3. Run the evaluation gate: it fails.
4. `reference_page` replaces `@reference@` with `toJSON record`, every `</` in it written as
   `<\/`, so no text of a README ends the script.
5. The platform offers `reference = { directory, self }: reference_page (machine_value
   (configuration { inherit directory self; })).reference;`, the generation gains
   `reference.html`, and the flake offers `packages.<system>.reference` from
   `reference.offer tree`.
6. The evaluation gate passes, `nix build .#reference` builds the page, and the whole gate
   passes.
7. Commit: `feat(platform): the page of the reference of the tree and of a machine`.

## Task 6: the domain of the reference in Rust

**Files:**
- Create: `crates/transition/core/reference` with `Cargo.toml`, `README.md` and `src/lib.rs`, and a
  module directory for each of `reference`, `reference_node`, `reference_adapter`,
  `setting_record`, `reference_instance`, `setting_value`, `value_origin`, `node_key` and
  `key_resolution`
- Modify: `Cargo.toml`, `Cargo.lock`

**Interfaces:**
- Produces: `Reference` built `From<ReferenceParts { nodes: Vec<ReferenceNode> }>` with
  `nodes()`, `maybe_node(&NodeKey) -> Option<&ReferenceNode>` and
  `closest_key(&NodeKey) -> &str`; `NodeKey` from a text such as `flavors.desktop.session.shell`;
  `KeyResolution::matches(node_key: &str, requested: &NodeKey) -> bool`, true where every segment
  is equal or the segment of the node is a placeholder `(name)`; `ReferenceNode` with `key()`,
  `variant()`, `cardinality()`, `cost()`, `description()`, `settings()`, `adapters()`,
  `instances()` and `maybe_adapter(name)`; `ReferenceInstance` with `entry_names()`,
  `maybe_adapter()` and `values()`; `SettingValue` with `path()`, `owner()`, `value()` and
  `origin()`; `ValueOrigin` with `Default` and `Configuration`.

Steps:

1. Write the tests inline: a key with names matches the key of its node with placeholders; a key
   of other segments matches nothing; the closest key of `flavors.desktop.foo` is the node that
   shares the most leading segments with it, the first in the order of the record where several
   share as many; an instance is selected by the names of its entries.
2. Run the gate `rust`: it fails.
3. Implement the types as the interfaces state them, every constructor `From` of its parts.
4. The gates `rust`, `clippy` and `rustfmt` pass.
5. Commit: `feat(reference): the domain of the reference of a machine`.

## Task 7: the use case explanation

**Files:**
- Create: `crates/transition/application/src/explanation/mod.rs` and its `parts`,
  `crates/transition/application/src/port/reference_source/mod.rs`, the fixture
  `crates/transition/application/src/fixture/reference_source/mod.rs`
- Modify: `composition`, `fixture/composition`, `port/mod.rs`, `fixture/mod.rs`, `lib.rs`,
  `error/mod.rs`, the application README

**Interfaces:**
- Consumes: `Reference`, `NodeKey` (task 6), the port `state_store`.
- Produces: the trait `ReferenceSource { fn try_read_reference(&self, path: &str) ->
  Result<Reference, Self::Error>; }`; `Explanation<C>` with `try_explain(&self,
  request: &ExplanationRequest) -> Result<ExplanationOutcome, Error>`, where
  `ExplanationRequest { generation: Option<String>, key: Option<String>, adapter: Option<String> }`
  and `ExplanationOutcome` is `Roots { nodes: Vec<ReferenceNode> }`,
  `Node { node: ReferenceNode }` or `Adapter { node: ReferenceNode, adapter: ReferenceAdapter }`;
  the error variant `Explanation { description: String }`, shown as `explain: <description>`.

Steps:

1. Split `Display` of the application error first, without a change of behavior: the arms of the
   variants whose name begins with `Storage` move into `fn write_storage(&self, formatter:
   &mut fmt::Formatter<'_>) -> fmt::Result`, whose last arm names every other variant in one
   pattern and returns `Ok(())`, and `fmt` sends those variants there in one arm. The gate
   `clippy` passes, since `fmt` shrinks below 100 lines.
2. Write the tests: without a key the outcome is the roots `system`, `flavors` and
   `preferences`; a key with names yields its node with only the instances of those names; a key
   and an adapter yield the adapter; an unknown key is the error `no node flavors.desktop.foo,
   closest flavors.(flavor)`; an unknown adapter is the error `no adapter foo of <key>`;
   without `generation` the record is `reference.json` of the machine generation of the current
   flavor generation of the state store.
3. Run the gate `rust`: it fails.
4. Implement the port, the fixture, the use case and the variant.
5. The gates `rust`, `clippy` and `rustfmt` pass.
6. Commit: `feat(explanation): the use case explain reads the reference of a generation`.

## Task 8: the adapter of the record

**Files:**
- Create: `crates/transition/infrastructure/source/reference/json_file` with `Cargo.toml`,
  `README.md` and `src` with `lib.rs`, `error` and one document module for each of node,
  adapter, setting, instance and value
- Modify: `Cargo.toml`, `Cargo.lock`, the composition of the presentation

**Interfaces:**
- Consumes: the JSON of task 4, the types of task 6.
- Produces: `ReferenceSource` of `json_file`, which reads the file with serde and builds the
  domain.

Steps:

1. Write the test: the text of a record with one port, one adapter and one instance decodes into a
   `Reference` whose node has the key, the adapter and a value of the origin `configuration`.
2. Run the gate `rust`: it fails.
3. Implement the documents as `serde::Deserialize` structs and their conversion `From` into the
   domain; a value of a setting stays the text of its JSON.
4. The gates `rust`, `clippy` and `rustfmt` pass.
5. Commit: `feat(reference_source): the adapter json_file reads reference.json`.

## Task 9: the request explain

**Files:**
- Modify: `crates/transition/presentation/command_line/src/arguments/request/mod.rs`, a module
  `explanation_lines` beside `program`, `program/mod.rs`, the README of the presentation

**Interfaces:**
- Consumes: `Explanation` (task 7), `ReferenceSource` of `json_file` (task 8).
- Produces: `cymenixos explain [key] [adapter] [--generation path]`.

Steps:

1. Write the tests of the lines: the roots are one line each, `cymenixos: system: <first sentence>`;
   a node prints `cymenixos: <key>`, its description one line each with `cymenixos: ` before it,
   `cymenixos: setting <path>: <type>, default <default>`, `cymenixos: adapter <name>: <first
   sentence>` and `cymenixos: <entry names>: adapter <name>`; an adapter prints its description,
   every setting with `<value> (default)` or `<value> (set)`, and `cymenixos: needs <key>` for
   every dependency.
2. Run the gate `rust`: it fails.
3. Implement the request and the lines; an error ends with the status 1 as every other.
4. The gates `rust`, `clippy` and `rustfmt` pass.
5. Commit: `feat(command_line): cymenixos explain`.

## Task 10: the gate and the machine

**Files:**
- Modify: the probe of the gate `boot` in `nix/flake/checks/boot`, `docs/GATES.md`
- Modify in nani: `nix/flake/packages/default.nix`, its README

Steps:

1. The probe of the gate `boot` runs `cymenixos explain flavors.<flavor>.startup.kernel` and
   reports `probe: explain kernel linux` where a line names the adapter `linux`, and the gate waits
   for that report.
2. Run the gate `boot`: it passes; `docs/GATES.md` states the check.
3. Run the whole gate; commit: `feat(gates): the gate boot checks cymenixos explain`.
4. nani offers `packages.x86_64-linux.reference = platform.reference { directory = ./nani;
   inherit self; };`, its README names it; once the lock of nani follows CymenixOS, `nix build
   .#reference` builds the page of nani.
5. Commit in nani: `feat(reference): the page of the reference of nani`.
