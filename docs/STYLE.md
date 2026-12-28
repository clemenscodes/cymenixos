# Style

The rules of Sous bind the new tree, and this page states them as they apply here, so that no rule
depends on a file outside this repository. `docs/GATES.md` lists the gate that enforces each rule a
search can check.

**Every rule of this page binds literally, universally and everywhere.** It binds every file,
every language, every layer, every directory, every name, every port, every setting, every
configuration, every output and every crate of the tree, and everyone who writes them, account or
agent. The section of a rule names where it was first stated, never where it stops: a rule
stated for Rust binds Nix, shell and Markdown wherever it can apply, and a rule of names binds every
identifier, path and key, also inside a document. A rule has no exception that this page does not
state. Nobody decides that a rule does not apply, that it is meant loosely, or that a case is too
small for it. Where a rule seems not to fit, the code is wrong, never the rule.

A document is prose: its sentences follow the rules of Markdown below, and every identifier, path
and key in it follows every other rule. The words of `nix/flake/checks/word/refused_forms.txt` and
the em dash appear in no text at all.

The rules bind the code of the tree. Foreign code is not ours: a text in the format of another
tool, such as the configuration an adapter hands to it, or a file an account owns, such as a script
an account retains as it is. It follows its own format and its owner, whatever words and
comments they demand. It lives in the directory `foreign_code` beside the adapter that uses it,
such as the file `policy.conf` in
`src/adapter/flavors/hardware/peripherals/printing/cups/foreign_code`, and no gate of this tree
reads that directory. Every file outside it is code of the tree, and every gate reads it.

## The first rule

**Every identifier says WHAT it is, never HOW it came to be.** This rule ranks above every other
rule, by far, and it is not negotiable. Every identifier, every key of a configuration and every
term contains a noun, the thing it names. A participle, an adjective or an adverb comes only in
front of the noun it qualifies and never alone, so `whole`, `written` and `own` are no names. Where
no noun fits, the name in the code is wrong, the code is renamed, and the word is never admitted.

## Nothing is flat

**Every tree of this repository is nested by its domain, as deep as the domain is, and nothing is
ever laid flat.** This binds every directory, every port and the name of every port, the
namespace of the adapters, the settings of every port and every adapter, every key of a
configuration, every output of the flake, every crate, every module and every document. The module
API of the old tree, such as `modules.io.printing`, `modules.display.lockscreen.hyprlock` and
`modules.shell.multiplexers.tmux`, is the least the new tree reaches, never more than it.

- A level is a concept of the domain. A concept with subconcepts is a level, and its subconcepts
  live inside it: printing and scanning are peripherals of the hardware, so they are
  `hardware.peripherals.printing` and `hardware.peripherals.scanning`, never `hardware.printing`
  beside `hardware.processor`.
- A name never repeats a level. A prefix or a suffix that repeats a parent or a concept its
  siblings share, such as `flavors_display_manager`, `display_manager` below `display`, or
  `key_size` beside `key_derivation`, is a level that is missing, and the level is introduced:
  `flavors.(flavor).display.manager`, `key.size` and `key.derivation`.
- Siblings share their parent and nothing more. Where several siblings share a concept their
  parent does not name, that concept is a level between them and their parent.
- The settings of a port or an adapter nest the same way: the settings of one concept are a
  structure of their own, such as `format = {version; cipher; key = {size; derivation;};}`, never
  a row of keys side by side.
- The path of a port is one path everywhere. Its directory, the directory of each of its adapters
  and the key at which a configuration fills the port all follow it: the port
  `system.storage.pools.(pool)` is the directory `src/adapter/system/storage/pools`, its adapter
  `gpt` is the directory `src/adapter/system/storage/pools/gpt`, and a configuration fills the
  pool `system` at `system.storage.pools.system` and selects the adapter there with
  `adapter = "gpt"`.
- An adjective in front of its noun, as the first rule demands it, is no level: `default_flavor`
  names a flavor, and `default` alone would be no name.
- One concept is one directory, and one port is one directory. A file that declares several ports,
  or a function that stamps out the ports of a level side by side, is flat.
- A tree that was laid flat is never built upon. It is nested first.

## Names

- Every identifier is English and states its full meaning: no abbreviation, no single letter and
  no shortened form. An acronym is spelled out, as `virtual_private_network`. A proper name that
  is only ever spelled as letters, such as the name of a tool, stays as it is.
- Every identifier is written in snake case: every attribute, binding, argument and key of a
  configuration, as Carte and Rust write them, so the move to Carte retains every name.
- A value is named for what it is, never for what an act left behind. The sentence "this value is
  a ..." completes with the name alone.
- A binding whose value is a function is named for the value it yields, such as `description`,
  `errors`, `filling`, `extension` or `assembly`.
- No identifier contains the words `written`, `given`, `at`, `of`, `over`, `wrote`, `number`,
  `found`, `one`, `other` or `later`, and no function is named `get`, `make`, `build`, `run`, `do`,
  `handle`, `process`, `execute`, `apply` or `perform`. The name of a test is a sentence and may
  contain them.
- Nothing in this repository speaks. A program does not say, tell, speak, ask or answer; it
  requests and it responds. `say`, `speak` and `aim` appear in no identifier.
- An error is called an error in every name, never a failure.
- No name is shadowed by a second value. Where no name comes to mind, the role of the value in the
  computation is its name.

## Errors

Every error is information, and destroying information is forbidden. An error is a value whose
`variant` names its kind, with its path in the configuration and the context of what is broken. A
check returns its errors as a list and never throws, and only a presentation turns errors into a
failure. A script never destroys an error: no `2>/dev/null`, no `|| true` and no status left
unchecked.

## Output

Every line a program, a script, a gate or a probe prints is a log line, never a sentence that
narrates. It starts with the name of what prints it, in lower case, and states the event in a few
words, with numbers in their units:

```
nani-machine: switched to p9wcz1dih7jw (23s)
disk-writer: partition encrypted (251s)
cymenixos: switched to generation 4
probe: hyprland running for clemens (6.3s)
boot 2: ready after 9.4s (limit 20s), probes done after 16.7s
error: swap-resumption: no device with uuid 37b869d4-81f1-4fbe-a7db-1769fd652f7a
```

An error starts with `error:`, then the name and the cause. A line never explains, never repeats
what the reader already knows, and states no cost, no subject such as "the machine" or "the
program", and no clause such as "after the start of QEMU" or "which cost an activation". A program
prints nothing for a step that changed nothing. The description of an error of the module system
follows the same form: the location, then what is wrong in a few words.

## Nothing remains for later

The code states what is, now. No shim for an older caller, no alias of a name that moved and no
code retained in case it is needed again. Code that nothing reaches is removed, and git retains what it
was.

## The core and the application

- The code below `src/core` and `src/application` reaches `builtins` alone: no package set, no
  library of nixpkgs and no package.
- Deciding and doing are apart. The core and the application decide: what they know arrives as an
  argument and leaves as a result, and the same arguments yield the same result every time. An
  adapter does what a decision states.
- No function recurses. A walk over a value uses `builtins.genericClosure`, and a result composed
  from the results of the children is read from a table the walk fills, as `type.composition`
  does.
- Two functions with the same body are one function.
- A value of the module system states its kind in `variant`, as a type, an error and a cost do,
  or in `module_system_variant`, as a port, an adapter and a selection do.

## Nix

- A Nix file is `<name>/default.nix`, never `<name>.nix`, and a `README.md` beside it states what
  it is for. The structure of the outputs of the flake is the structure of the directories: an
  output lives at `nix/flake/<output>`.
- No Nix file contains a comment.
- A derivation is called through `callPackage`, `runCommand` is not used, and a script is a
  `writeShellApplication`. Every input of a derivation is an argument, so it can be overridden.
- `with` is never used, `inherit` is used wherever it applies, and no integer literal contains an
  underscore. An attribute taken unchanged from a set is inherited, `inherit (node) name;` and never
  `name = node.name;`, and the sets a file reaches often, `builtins`, `lib` and `packages`, are
  inherited at its top, so no call repeats their name.
- Every step has a name in a `let ... in`: a lambda that is more than a projection, a list built
  from a condition, and a value a later step reads. `lib.optional` and `lib.optionals` build a list
  from a condition outside `src/core` and `src/application`, and no helper exists twice.
- No line of a Nix file is longer than 100 characters, and a line stays within 80 where the code
  allows it. The formatter of the flake, nixfmt through treefmt with a width of 80, formats every
  Nix file of the new tree: `nix fmt` applies it, and the gate `format` refuses what it would
  change.

## Shell

- A variable is a noun for what it contains, and a function is a verb with its noun.
- Control flow is `if`. `&&` and `||` are never used for control flow.
- An option is written in its long form where the program has one, `--recursive`, not `-r`.
- Every expansion is quoted.
- A script contains no comment.

## Markdown

- A Markdown file is named in upper snake case, such as `README.md` and `ROADMAP.md`.
- Every text a human reads is natural English that sounds the way people speak.

## Tests

- Tests come first. A behavior is expressed as a case that fails, the code is written until it
  passes, and the code that resulted is what stays.
- Every concept has `tests/default.nix`, a list of cases. A case is `{ name; outcome;
  expectation; }`, and its outcome and its expectation are plain data.
- Every rule has a case, including every value that must not be expressible.
- `nix/flake/checks/default.nix` names every directory whose cases the gate `evaluation` runs.

## Rust

These rules were first stated for the crates below `crates`, and like every rule of this page
they bind wherever they can apply.

### Crates

- The crates of a family live below `crates/<family>`: `core` contains a crate for every
  concept of the domain, `application` is one crate with the use cases and their driven ports,
  every adapter is a crate at `infrastructure/<port>/<tool>`, the path of its port followed by its
  tool, and every program is a crate below `presentation`. An inner layer never depends on an outer
  one, so the graph of the crates is the wall between the layers.
- A family is a bounded context, and its core is private to it: only its application names it. A
  core is `no_std` and depends on no crate but the cores of its family and
  `domain_driven_design_application`, and so does the application, which publishes every port in
  types of its own. Every other crate enters through an adapter that fills a port of the
  application, and the presentation composes the adapters. A core has a rule: values that only
  cross a port are types of the application.
- A decision, a loop or an order of steps that speaks values of the application is a use case and
  lives in the application. An adapter translates the bytes, files, sockets and programs of its
  tool, and offers the application single steps.
- A crate is named for its full path below `crates`, every segment joined by an underscore:
  `crates/transition/core/storage/table` is `transition_core_storage_table`. Its root contains `Cargo.toml`, `README.md` and
  `src`, and nothing else a rule does not name.
- A dependency is a member of `[workspace.dependencies]`, pinned exactly as `=x.y.z`, and no crate
  outside an adapter or a presentation names a technology, such as a format, a protocol or an
  operating system.
- No crate admits `unsafe`, and no crate allows a lint: a lint that fires shows that the code is
  wrong. The one exception, decided by the owner on 2026-12-10, is a crate whose whole purpose is
  a boundary to C that a foreign program loads, such as the library `libsystemd.so.0` of the
  repository `runit-socket-activation`: it admits `unsafe` at that boundary alone.

### Files and modules

- Every file is `lib.rs`, `main.rs` or `mod.rs`. A concept is a directory, it lives in the
  `mod.rs` of that directory, and a `mod.rs` defines exactly one struct, one enum or one trait,
  with its impls and its tests.
- A subconcept of a concept is a directory inside it. No module is named `util`, `utils`,
  `helpers`, `common`, `misc` or `shared`.
- A layer publishes the concepts that leave it, each as a module, and the error as a bare type.
  There is no glob import outside a test module, no prelude, and no `pub use` of an item of another
  crate.
- Every type is private until something outside fails to compile, and its fields are private:
  read access is a getter named for what it returns.

### Types

- A value with a meaning in the domain is a named type, and a primitive appears only inside the
  type that gives it meaning. A `bool` that names a state is an enum of two variants.
- There is no tuple, no tuple struct and no newtype wrapper: a struct has named fields, always.
- Every constructor is `From`, or `TryFrom` where it can fail, and a constructor that needs several
  values receives one named struct of them. There is no `new`.
- `derive` names every trait the type supports, in the order `Clone`, `Debug`, `PartialEq`, `Eq`,
  `Hash`, `PartialOrd`, `Ord`, `Copy`, `Default`. Where a standard trait exists for a task, such
  as `Display` for text a human reads, it is implemented.

### Functions

- A function is a verb, a variable a noun. A function that returns a `Result` is named `try_` and
  its verb and noun, and only a getter returns an `Option`, named `maybe_` and its noun.
- A call receives plain variables, never an expression, and a match names every variant without
  a wildcard.
- Deciding and doing are apart. The core and the application decide; an adapter reaches the
  world: the file system, processes, the clock and every other dependency, through a port, a
  trait the application declares.
- `main.rs` only wires: it contains no `impl`, no function besides `main`, no type and no
  decision.

### Errors

- Every error is information. A failure contains the reason, the location and the context of what
  is broken. `unwrap`, `expect`, `let _ =` and `.ok()` on a `Result` are absent, and so is every
  conversion of an error into a default.
- An error is a type named `Error`, or its concept and `Error`, in a module `error`, and it
  implements `Display` and `core::error::Error`.

### Tests

- Tests come first, and they live inline, in a `#[cfg(test)] mod tests` at the bottom of the file
  of what they prove.
- A unit test starts no program and touches no infrastructure. An adapter is tested against the
  real thing in a test of its own, and the gate `boot` is the test of the whole machine.
- Every test is three blocks in this order, the arrangement, the act and the assertion, separated
  by exactly one blank line.
- `cargo nextest run` runs the tests, through the gate `rust`, and the gates `clippy` and
  `rustfmt` read every crate.
