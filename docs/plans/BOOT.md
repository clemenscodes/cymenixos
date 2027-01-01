# The boot of a machine: plan for M3

> **For agentic workers:** REQUIRED SUB-SKILL: Use subagent-driven-development (recommended) or executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A machine described through ports and adapters boots in QEMU to its login prompt without NixOS and without systemd: GRUB as the payload of Libreboot loads the menu of the adapter `grub_libreboot`, the kernel `linux` starts the initramfs `cpio`, whose `/init` is a plan the executor `cymenixos-plan` follows, `switch_root` hands off to the activation of the generation, a plan as well, which hands off to `runit`, whose stages and services are plans, and `agetty` shows the prompt on the serial console.

**Architecture:** The executor of plans is a family of crates in Rust after the layers of `docs/ARCHITECTURE.md`. The packages of concepts below `core` declare the ports of the start, the services, the storage, the identity, the hardware and the generation, and know no tool. Every adapter below `adapter/<port>/<tool>` knows its tool and contributes its work as typed values. The platform below `platform/linux` composes the adapters, assembles a machine with its generation and writes its disk image, and the gate `boot` boots that image.

**Tech Stack:** Nix 2.34; Rust 1.99 with the edition 2024, serde, serde_json and clap; nixpkgs for `linux`, `makeModulesClosure`, `makeInitrdNG`, `closureInfo`, util-linux, kmod, coreutils, busybox, runit, eudev, e2fsprogs, GRUB 2.14, xorriso and QEMU with KVM.

## Global Constraints

- `CLAUDE.md`, `docs/STYLE.md` and `docs/GATES.md` bind every task; from Task 1 on the section "Rust" of `docs/STYLE.md` binds every crate. No step reads a file of Sous or assumes a path of it.
- Every identifier contains a noun and is written in snake case, none is shortened, none contains a word `docs/STYLE.md` refuses in names, and no name shadows another.
- No file of the new tree contains a word of `nix/flake/checks/word/refused_forms.txt`, and no text contains an em dash.
- The code below `core` and `application` reaches `builtins` alone. Nothing in the new tree knows systemd, and no logic runs on the machine as a script: every step on the machine is a plan of the executor.
- No Nix file, script or file of Rust contains a comment, and every directory with a `default.nix` or a `Cargo.toml` has a `README.md` beside it.
- A flake sees tracked files alone: `git add` every new file before a gate runs.
- The gate is every check whose derivation the change alters, built side by side, and `evaluation`, as `docs/GATES.md` states, and only exit code 0 counts. The gate `boot` needs the system feature `kvm`.
- A commit message has the form `type(scope): text` and names no assistant as its author or coauthor. A commit is signed; where gpg cannot sign, the work stops and the owner is told. Nothing is pushed.

---

### Task 1: The executor of plans in Rust

**Files:**
- Create: `Cargo.toml`, `Cargo.lock`, every crate below `crates/plan`, `nix/flake/packages/{default.nix,README.md}`, `nix/flake/packages/plan/{default.nix,README.md}`, `nix/flake/checks/{clippy,rustfmt}/{default.nix,README.md}`
- Modify: `docs/STYLE.md`, `flake.nix`, `nix/flake/checks/default.nix`, `nix/flake/checks/{comment,readme}/{default.nix,README.md}` (replace each named file whole)

**Interfaces:**
- Consumes: the gates of M0.
- Produces:
  - The section "Rust" of `docs/STYLE.md`, which binds every crate.
  - The family `plan`: `plan_core_plan` (a plan, its steps, invocations, arguments, environment variables and retries, and the order of its steps), `plan_application` (the use case `conductor` and the driven ports `program_runner`, `process_replacement`, `kernel_parameter_reader`, `pause` and `plan_source`), the adapters `child_process`, `execve`, `proc_file_system`, `thread` and `json_file`, and the program `cymenixos-plan`, which receives the path of a plan.
  - A plan is JSON: `{ steps = [{ name; invocation = { program; arguments = [{ variant = "text"; text; } | { variant = "kernel_parameter"; parameter_name; }]; environment = { <name> = <value>; }; }; predecessors = [names]; retry = { interval_milliseconds; time_bound_milliseconds; }; }]; handoff = invocation; rescue = invocation; }`, every field but `name`, `invocation` and `program` optional, and a first line that begins with `#!` is left out.
  - `packages.x86_64-linux.plan`, built by `rustPlatform.buildRustPackage` with nextest, and the gates `rust`, `clippy` and `rustfmt`; the gate `comment` refuses comments in files of Rust, and the gate `readme` a crate without a `README.md`.

- [ ] **Step 1: Write the cases first**

Replace the whole content of `docs/STYLE.md` with:

```markdown
# Style

The rules of Sous bind the new tree, and this page states them as they apply here, so that no rule
depends on a file outside this repository. They bind code; a document is prose and is free, except
for the words of `nix/flake/checks/word/refused_forms.txt` and the em dash, which no text contains.
`docs/GATES.md` lists the gate that enforces each rule a search can check.

## The first rule

**Every identifier says WHAT it is, never HOW it came to be.** This rule ranks above every other
rule, by far, and it is not negotiable. Every identifier, every key of a configuration and every
term contains a noun, the thing it names. A participle, an adjective or an adverb comes only in
front of the noun it qualifies and never alone, so `whole`, `written` and `own` are no names. Where
no noun fits, the name in the code is wrong, the code is renamed, and the word is never admitted.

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

## Nothing remains for later

The code states what is, now. No shim for an older caller, no alias of a name that moved and no
code retained in case it is needed again. Code that nothing reaches is removed, and git retains what it
was.

## The core and the application

- The code below `core` and `application` reaches `builtins` alone: no package set, no library of
  nixpkgs and no package.
- Deciding and doing are apart. The core and the application decide: what they know arrives as an
  argument and leaves as a result, and the same arguments yield the same result every time. An
  adapter does what a decision states.
- No function recurses. A walk over a value uses `builtins.genericClosure`, and a result composed
  from the results of the children is read from a table the walk fills, as `type.composition`
  does.
- Two functions with the same body are one function.
- A value of the module system states its kind in `variant`, as a type, an error and a cost do,
  or in `module_system_variant`, as a port, an adapter, a selection and a contribution do.

## Nix

- A Nix file is `<name>/default.nix`, never `<name>.nix`, and a `README.md` beside it states what
  it is for. The structure of the outputs of the flake is the structure of the directories: an
  output lives at `nix/flake/<output>`.
- No Nix file contains a comment.
- A derivation is called through `callPackage`, `runCommand` is not used, and a script is a
  `writeShellApplication`. Every input of a derivation is an argument, so it can be overridden.
- `with` is never used, `inherit` is used wherever it applies, and no integer literal contains an
  underscore.

## Shell

- A variable is a noun for what it contains, and a function is a verb with its noun.
- Control flow is `if`. `&&` and `||` are never used for control flow.
- An option is written in its long form where the program has one, `--recursive`, not `-r`.
- Every expansion is quoted.
- A script contains no comment.

## Markdown

- A Markdown file is named in upper snake case, such as `README.md` and `ROADMAP.md`.
- Every text a person reads is natural English that sounds the way people speak.

## Tests

- Tests come first. A behavior is expressed as a case that fails, the code is written until it
  passes, and the code that resulted is what stays.
- Every concept has `tests/default.nix`, a list of cases. A case is `{ name; outcome;
  expectation; }`, and its outcome and its expectation are plain data.
- Every rule has a case, including every value that must not be expressible.
- `nix/flake/checks/default.nix` names every directory whose cases the gate `evaluation` runs.

## Rust

These rules bind every crate below `crates`.

### Crates

- The crates of a family live below `crates/<family>`: `core` contains a crate for every concept
  of the domain, `application` is one crate with the use cases and their driven ports, every
  adapter is a crate at `adapter/<port>/<tool>`, and every program is a crate below
  `presentation`. An inner layer never depends on an outer one, so the graph of the crates is the
  wall between the layers.
- A crate is named for its full path below `crates`, every segment joined by an underscore:
  `crates/plan/core/plan` is `plan_core_plan`. Its root contains `Cargo.toml`, `README.md` and
  `src`, and nothing else a rule does not name.
- A dependency is a member of `[workspace.dependencies]`, pinned exactly as `=x.y.z`, and no crate
  outside an adapter or a presentation names a technology, such as a format, a protocol or an
  operating system.
- No crate admits `unsafe`, and no crate allows a lint: a lint that fires shows that the code is
  wrong.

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
  as `Display` for text a person reads, it is implemented.

### Functions

- A function is a verb, a variable a noun. A function that returns a `Result` is named `try_` and
  its verb and noun, and only a getter returns an `Option`, named `maybe_` and its noun.
- A call receives plain variables, never an expression, and a match names every variant without
  a wildcard.
- Deciding and doing are apart. The core and the application decide; an adapter reaches the
  world: the file system, processes, the clock and every other dependency, through a port, a
  trait the domain or the application declares.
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
```

Create `Cargo.toml`:

```text
[workspace]
resolver = "3"
members = [
  "crates/plan/core/plan",
  "crates/plan/application",
  "crates/plan/adapter/kernel_parameter_reader/proc_file_system",
  "crates/plan/adapter/pause/thread",
  "crates/plan/adapter/plan_source/json_file",
  "crates/plan/adapter/process_replacement/execve",
  "crates/plan/adapter/program_runner/child_process",
  "crates/plan/presentation/command_line",
]

[workspace.package]
edition = "2024"
version = "0.1.0"
publish = false

[workspace.dependencies]
plan_adapter_kernel_parameter_reader_proc_file_system = { path = "crates/plan/adapter/kernel_parameter_reader/proc_file_system" }
plan_adapter_pause_thread = { path = "crates/plan/adapter/pause/thread" }
plan_adapter_plan_source_json_file = { path = "crates/plan/adapter/plan_source/json_file" }
plan_adapter_process_replacement_execve = { path = "crates/plan/adapter/process_replacement/execve" }
plan_adapter_program_runner_child_process = { path = "crates/plan/adapter/program_runner/child_process" }
plan_application = { path = "crates/plan/application" }
plan_core_plan = { path = "crates/plan/core/plan" }
clap = { version = "=4.6.10", features = ["derive"] }
serde = { version = "=1.0.229", features = ["derive"] }
serde_json = "=1.0.154"

[workspace.lints.rust]
unsafe_code = "forbid"

[workspace.lints.clippy]
all = { level = "deny", priority = -1 }
pedantic = { level = "deny", priority = -1 }
missing_errors_doc = "allow"
```

Create `Cargo.lock`:

```text
# This file is automatically @generated by Cargo.
# It is not intended for manual editing.
version = 4

[[package]]
name = "anstream"
version = "1.0.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "824a212faf96e9acacdbd09febd34438f8f711fb84e09a8916013cd7815ca28d"
dependencies = [
 "anstyle",
 "anstyle-parse",
 "anstyle-query",
 "anstyle-wincon",
 "colorchoice",
 "is_terminal_polyfill",
 "utf8parse",
]

[[package]]
name = "anstyle"
version = "1.0.14"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "940b3a0ca603d1eade50a4846a2afffd5ef57a9feac2c0e2ec2e14f9ead76000"

[[package]]
name = "anstyle-parse"
version = "1.0.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "52ce7f38b242319f7cabaa6813055467063ecdc9d355bbb4ce0c68908cd8130e"
dependencies = [
 "utf8parse",
]

[[package]]
name = "anstyle-query"
version = "1.1.5"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "40c48f72fd53cd289104fc64099abca73db4166ad86ea0b4341abe65af83dadc"
dependencies = [
 "windows-sys",
]

[[package]]
name = "anstyle-wincon"
version = "3.0.11"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "291e6a250ff86cd4a820112fb8898808a366d8f9f58ce16d1f538353ad55747d"
dependencies = [
 "anstyle",
 "once_cell_polyfill",
 "windows-sys",
]

[[package]]
name = "clap"
version = "4.6.10"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "50066ca966813ca8957ee15361752f19424a8ff620dbe9c8993d9f99d99b04b3"
dependencies = [
 "clap_builder",
 "clap_derive",
]

[[package]]
name = "clap_builder"
version = "4.6.10"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "a0ed97c96ef4efb3cc84e09fa388df4463e7cc3224ec38d7b1d9e45749333590"
dependencies = [
 "anstream",
 "anstyle",
 "clap_lex",
 "strsim",
]

[[package]]
name = "clap_derive"
version = "4.6.9"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "b4c174f11f949b9ca8c60580925e282b9cbd5454750e506f08648b2038080cd7"
dependencies = [
 "heck",
 "proc-macro2",
 "quote",
 "syn",
]

[[package]]
name = "clap_lex"
version = "1.1.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "e0921b3876b3a1df8a1c9f912e7f94342458022c2e84288015893d83c4d62a79"

[[package]]
name = "colorchoice"
version = "1.0.5"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "1d07550c9036bf2ae0c684c4297d503f838287c83c53686d05370d0e139ae570"

[[package]]
name = "heck"
version = "0.5.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "2304e00983f87ffb38b55b444b5e3b60a884b5d30c0fca7d82fe33449bbe55ea"

[[package]]
name = "is_terminal_polyfill"
version = "1.70.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "a6cb138bb79a146c1bd460005623e142ef0181e3d0219cb493e02f7d08a35695"

[[package]]
name = "itoa"
version = "1.0.19"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "3bd1574e617a9a6c1f8f8181bd7e841e1f20e4277607ef28945765188d6284d4"

[[package]]
name = "memchr"
version = "2.8.3"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "cf8baf1c55e62ffcace7a9f06f4bd9cd3f0c4beb022d3b367256b91b87513d98"

[[package]]
name = "once_cell_polyfill"
version = "1.70.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "384b8ab6d37215f3c5301a95a4accb5d64aa607f1fcb26a11b5303878451b4fe"

[[package]]
name = "plan_adapter_kernel_parameter_reader_proc_file_system"
version = "0.1.0"
dependencies = [
 "plan_application",
]

[[package]]
name = "plan_adapter_pause_thread"
version = "0.1.0"
dependencies = [
 "plan_application",
]

[[package]]
name = "plan_adapter_plan_source_json_file"
version = "0.1.0"
dependencies = [
 "plan_application",
 "plan_core_plan",
 "serde",
 "serde_json",
]

[[package]]
name = "plan_adapter_process_replacement_execve"
version = "0.1.0"
dependencies = [
 "plan_application",
]

[[package]]
name = "plan_adapter_program_runner_child_process"
version = "0.1.0"
dependencies = [
 "plan_application",
]

[[package]]
name = "plan_application"
version = "0.1.0"
dependencies = [
 "plan_core_plan",
]

[[package]]
name = "plan_core_plan"
version = "0.1.0"

[[package]]
name = "plan_presentation_command_line"
version = "0.1.0"
dependencies = [
 "clap",
 "plan_adapter_kernel_parameter_reader_proc_file_system",
 "plan_adapter_pause_thread",
 "plan_adapter_plan_source_json_file",
 "plan_adapter_process_replacement_execve",
 "plan_adapter_program_runner_child_process",
 "plan_application",
]

[[package]]
name = "proc-macro2"
version = "1.0.107"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "985e7ec9bb745e6ce6535b544d84d6cd6f7ad8bd711c398938ae983b91a766d9"
dependencies = [
 "unicode-ident",
]

[[package]]
name = "quote"
version = "1.0.47"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "1fbf4db142a473a8d80c26bbf18454ed458bf8d26c8219c331daecfdbd079001"
dependencies = [
 "proc-macro2",
]

[[package]]
name = "serde"
version = "1.0.229"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "4148590afebada386688f18773da617792bf2ef03ffc1e4cbd2b1d45b023e0ba"
dependencies = [
 "serde_core",
 "serde_derive",
]

[[package]]
name = "serde_core"
version = "1.0.229"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "67dca2c9c51e58a4791a4b1ed58308b39c64224d349a935ab5039aa360942a48"
dependencies = [
 "serde_derive",
]

[[package]]
name = "serde_derive"
version = "1.0.229"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "e7a5d71263a5a7d47b41f6b3f06ba276f10cc18b0931f1799f710578e2309348"
dependencies = [
 "proc-macro2",
 "quote",
 "syn",
]

[[package]]
name = "serde_json"
version = "1.0.154"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "e7e9cc8b1b85264074fbcc02a88680c4096b1e47df8f739dceb03bf482f04bd6"
dependencies = [
 "itoa",
 "memchr",
 "serde",
 "serde_core",
 "zmij",
]

[[package]]
name = "strsim"
version = "0.11.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "7da8b5736845d9f2fcb837ea5d9e2628564b3b043a70948a3f0b778838c5fb4f"

[[package]]
name = "syn"
version = "3.0.10"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "4ae9ccbea3a7b0b09443036490c8f34a8b1b760fd345e5c0dae0aac718faea79"
dependencies = [
 "proc-macro2",
 "quote",
 "unicode-ident",
]

[[package]]
name = "unicode-ident"
version = "1.0.27"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "a2c754d6c33795a1c324727428e5a7dedb5b06195f9890bdbcba760d3e246563"

[[package]]
name = "utf8parse"
version = "0.2.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "06abde3611657adf66d383f00b093d7faecc7fa57071cce2578660c9f1010821"

[[package]]
name = "windows-link"
version = "0.2.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "f0805222e57f7521d6a62e36fa9163bc891acd422f971defe97d64e70d0a4fe5"

[[package]]
name = "windows-sys"
version = "0.61.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "ae137229bcbd6cdf0f7b80a31df61766145077ddf49416a728b02cb3921ff3fc"
dependencies = [
 "windows-link",
]

[[package]]
name = "zmij"
version = "1.0.23"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "29666d0abbfad1e3dc4dcf6144730dd3a3ab225bbbdac83319345b1b44ccfc1b"
```

Create `nix/flake/packages/README.md`:

```markdown
# Packages

The pure packages of CymenixOS, each built from the crates below `crates` and known to no
module. `plan` is the executor of plans.
```

Create `nix/flake/packages/default.nix`:

```nix
{callPackage}: {
  plan = callPackage ./plan {};
}
```

Create `nix/flake/packages/plan/README.md`:

```markdown
# Plan

The program `cymenixos-plan`, the executor of plans, built from the crates of the family `plan`
as a pure package. Its build runs every test of the workspace through nextest. A plan is a file of
JSON, whose first line may name the program as its interpreter, so a plan is an executable of its
own: the init of an initramfs, a stage of a service manager or the run of a service.
```

Create `nix/flake/packages/plan/default.nix`:

```nix
{
  cargo-nextest,
  lib,
  rustPlatform,
}:
rustPlatform.buildRustPackage {
  pname = "cymenixos-plan";
  version = "0.1.0";
  src = lib.fileset.toSource {
    root = ../../../..;
    fileset = lib.fileset.unions [
      ../../../../Cargo.toml
      ../../../../Cargo.lock
      ../../../../crates
    ];
  };
  cargoLock.lockFile = ../../../../Cargo.lock;
  cargoBuildFlags = ["--package" "plan_presentation_command_line"];
  nativeCheckInputs = [cargo-nextest];
  useNextest = true;
  meta.mainProgram = "cymenixos-plan";
}
```

Create `nix/flake/checks/clippy/README.md`:

```markdown
# Clippy

Refuses every crate in which clippy finds a lint, with every lint of `all` and `pedantic` denied
by the workspace.
```

Create `nix/flake/checks/clippy/default.nix`:

```nix
{
  clippy,
  plan,
}:
plan.overrideAttrs (attributes: {
  pname = "clippy";
  nativeBuildInputs = attributes.nativeBuildInputs ++ [clippy];
  buildPhase = ''
    cargo clippy --all-targets --offline --frozen -- --deny warnings
  '';
  doCheck = false;
  installPhase = ''
    touch "$out"
  '';
})
```

Create `nix/flake/checks/rustfmt/README.md`:

```markdown
# Rustfmt

Refuses every file of Rust that rustfmt would change.
```

Create `nix/flake/checks/rustfmt/default.nix`:

```nix
{
  findutils,
  rustfmt,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "rustfmt";
  src = source;
  nativeBuildInputs = [findutils rustfmt];
  buildPhase = ''
    find crates -type f -name '*.rs' -exec rustfmt --check --edition 2024 {} +
  '';
  installPhase = ''
    touch "$out"
  '';
}
```

Replace the whole content of `nix/flake/checks/comment/README.md` with:

```markdown
# Comment

Refuses every comment in a Nix file, a shell script or a file of Rust. What a module is for is in the
`README.md` beside it.
```

Replace the whole content of `nix/flake/checks/comment/default.nix` with:

```nix
{
  findutils,
  gawk,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "comment";
  src = source;
  nativeBuildInputs = [
    findutils
    gawk
  ];
  buildPhase = ''
    if ! find . -type f \( -name '*.nix' -or -name '*.sh' \) -exec awk '
      FNR == 1 && /^#!/ { next }
      /^[[:space:]]*#/ { print "[COMMENT] " FILENAME ":" FNR ": " $0; comment = 1 }
      END { exit comment }
    ' {} +; then
      echo "[COMMENT] the lines above are comments, and code contains no comments."
      exit 1
    fi
    if ! find . -type f -name '*.rs' -exec awk '
      /^[[:space:]]*\/\// { print "[COMMENT] " FILENAME ":" FNR ": " $0; comment = 1 }
      END { exit comment }
    ' {} +; then
      echo "[COMMENT] the lines above are comments, and a crate contains no comments."
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
```

Replace the whole content of `nix/flake/checks/readme/README.md` with:

```markdown
# Readme

Refuses every directory with a `default.nix` or a `Cargo.toml` and no `README.md` beside it.
```

Replace the whole content of `nix/flake/checks/readme/default.nix` with:

```nix
{
  findutils,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "readme";
  src = source;
  nativeBuildInputs = [findutils];
  buildPhase = ''
    find . -type f \( -name default.nix -or -name Cargo.toml \) -print0 | sort --zero-terminated > "$NIX_BUILD_TOP/modules"
    absence_count=0
    while IFS= read -r -d "" module; do
      directory=$(dirname "$module")
      if [ ! -f "$directory/README.md" ]; then
        echo "[README] $directory has a module and no README.md beside it."
        absence_count=$((absence_count + 1))
      fi
    done < "$NIX_BUILD_TOP/modules"
    if [ "$absence_count" != 0 ]; then
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
```

Replace the whole content of `flake.nix` with:

```nix
{
  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://cache.nixos-cuda.org"
      "https://hyprland.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    ];
  };
  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };
    wootswitch = {
      url = "github:clemenscodes/wootswitch";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    hyprhook = {
      url = "github:clemenscodes/hyprhook";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    impermanence = {
      url = "github:nix-community/impermanence";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nixvirt = {
      url = "github:clemenscodes/NixVirt";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    catppuccin = {
      url = "github:catppuccin/nix/86996e2c4ee6a091fddb10de56dd21a1a5972bcb";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
        home-manager = {
          follows = "home-manager";
        };
      };
    };
    anyrun = {
      url = "github:anyrun-org/anyrun";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    cymenixvim = {
      url = "github:clemenscodes/cymenixvim";
    };
    xremap-flake = {
      url = "github:xremap/nix-flake/8001f37b1ffe86e76b62f36afadee2f4acf90e70";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    pwndbg = {
      url = "github:pwndbg/pwndbg";
    };
    umu = {
      url = "github:Open-Wine-Components/umu-launcher?dir=packaging/nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    lutris-overlay = {
      url = "github:clemenscodes/lutris-overlay";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    yubikey-guide = {
      url = "github:drduh/YubiKey-Guide";
      flake = false;
    };
    obs-vkcapture = {
      url = "github:clemenscodes/obs-vkcapture";
      flake = false;
    };
    w3c = {
      url = "github:clemenscodes/W3ChampionsOnLinux";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    peon-ping = {
      url = "github:clemenscodes/peon-ping";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    evglow = {
      url = "github:clemenscodes/evglow";
    };
    claude = {
      url = "github:sadjow/claude-code-nix";
    };
    codex = {
      url = "github:sadjow/codex-cli-nix";
    };
    zed = {
      url = "github:zed-industries/zed/v0.225.13";
    };
    voxtype = {
      url = "github:peteonrails/voxtype";
    };
    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    hyprland.url = "github:hyprwm/Hyprland";
    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins";
      inputs.hyprland.follows = "hyprland";
    };
  };
  outputs = {
    self,
    nixpkgs,
    ...
  } @ inputs: let
    inherit (pkgs) lib;
    system = "x86_64-linux";
    overlays = import ./overlays {
      inherit
        inputs
        pkgs
        lib
        system
        ;
    };
    pkgs = import nixpkgs {
      inherit system;
      overlays =
        overlays
        ++ [
          inputs.nix-cachyos-kernel.overlays.default
          inputs.nix-vscode-extensions.overlays.default
        ];
      config = {
        allowUnfreePredicate = pkg:
          builtins.elem (lib.getName pkg) [
            "nvidia-x11"
            "nvidia-settings"
            "nvidia-persistenced"
            "vscode"
            "vscode-extension-fill-labs-dependi"
            "vscode-extension-ms-vscode-remote-remote-wsl"
            "vscode-extension-ms-vscode-remote-remote-ssh-edit"
            "vscode-extension-ms-vscode-remote-remote-ssh"
            "vscode-extension-ms-vscode-remote-explorer"
            "vscode-extension-anthropic-claude-code"
            "claude-code"
          ];
        permittedInsecurePackages = [
          "nodejs-20.20.2"
          "nodejs-slim-20.20.2"
          # bitwarden-desktop still depends on electron_39 (EOL). Drop once
          # nixpkgs bumps bitwarden-desktop to a supported electron.
          "electron-39.8.10"
        ];
      };
    };
  in {
    formatter = {
      ${system} = pkgs.alejandra;
    };

    packages = {
      ${system} =
        {
          inherit (pkgs) tongo vscode-powerpc-syntax;
        }
        // import ./nix/flake/packages {
          inherit (pkgs) callPackage;
        };
    };

    devShells = {
      ${system} = {
        default = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            cymenixos-scripts
            nil
            alejandra
          ];
        };
      };
    };

    checks = {
      ${system} = import ./nix/flake/checks {
        inherit (pkgs) callPackage lib;
      };
    };

    nixosModules = {
      ${system} = {
        default = import ./modules {
          inherit inputs pkgs lib;
          cymenixos = self;
        };
      };
    };
  };
}
```

Replace the whole content of `nix/flake/checks/default.nix` with:

```nix
{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "crates" "docs" "nix"]);
  };
  core = import ../../../core;
  inherit (core) module_system;
  plan = callPackage ../packages/plan {};
  module_system_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
  core_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit core;}) [
    "core/authority"
    "core/authentication"
    "core/permission"
    "core/composition"
    "application/machine_assembly"
    "application/environment_assembly"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  clippy = callPackage ./clippy {inherit plan;};
  evaluation = callPackage ./evaluation {cases = module_system_cases ++ core_cases;};
  rust = plan;
  rustfmt = callPackage ./rustfmt {inherit source;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add crates nix docs flake.nix Cargo.toml Cargo.lock && nix flake check --print-build-logs`
Expected: exit code 1, with `error: lib.fileset.unions: Element 2 (.../crates) is a path that does not exist.`.

- [ ] **Step 3: Write the implementation**

Create `crates/plan/adapter/kernel_parameter_reader/proc_file_system/Cargo.toml`:

```text
[package]
name = "plan_adapter_kernel_parameter_reader_proc_file_system"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
plan_application.workspace = true

[lints]
workspace = true
```

Create `crates/plan/adapter/kernel_parameter_reader/proc_file_system/README.md`:

```markdown
# plan_adapter_kernel_parameter_reader_proc_file_system

The adapter of the port `kernel_parameter_reader` that reads the command line of the kernel from
`/proc/cmdline`.
```

Create `crates/plan/adapter/kernel_parameter_reader/proc_file_system/src/error/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    pub(crate) path: String,
    pub(crate) description: String,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self { path, description } = self;
        write!(formatter, "{path}: {description}")
    }
}

impl core::error::Error for Error {}
```

Create `crates/plan/adapter/kernel_parameter_reader/proc_file_system/src/lib.rs`:

```text
mod error;

use std::fs;
use std::path::PathBuf;

use plan_application::kernel_parameters::KernelParameters;
use plan_application::port::kernel_parameter_reader;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct KernelParameterReader {
    command_line_path: PathBuf,
}

impl From<()> for KernelParameterReader {
    fn from((): ()) -> Self {
        let command_line_path = PathBuf::from("/proc/cmdline");
        Self { command_line_path }
    }
}

impl kernel_parameter_reader::KernelParameterReader for KernelParameterReader {
    type Error = Error;

    fn try_read_kernel_parameters(&self) -> Result<KernelParameters, Self::Error> {
        let path = &self.command_line_path;
        let command_line = fs::read_to_string(path).map_err(|source| Error {
            path: path.display().to_string(),
            description: source.to_string(),
        })?;
        let command_line_text = command_line.as_str();
        Ok(KernelParameters::from(command_line_text))
    }
}
```

Create `crates/plan/adapter/pause/thread/Cargo.toml`:

```text
[package]
name = "plan_adapter_pause_thread"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
plan_application.workspace = true

[lints]
workspace = true
```

Create `crates/plan/adapter/pause/thread/README.md`:

```markdown
# plan_adapter_pause_thread

The adapter of the port `pause` that pauses the thread for a duration, between two attempts of a
step.
```

Create `crates/plan/adapter/pause/thread/src/lib.rs`:

```text
use core::time::Duration;
use std::thread;

use plan_application::port::pause;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Pause;

impl From<()> for Pause {
    fn from((): ()) -> Self {
        Self
    }
}

impl pause::Pause for Pause {
    fn pause(&self, duration: Duration) {
        thread::sleep(duration);
    }
}
```

Create `crates/plan/adapter/plan_source/json_file/Cargo.toml`:

```text
[package]
name = "plan_adapter_plan_source_json_file"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
plan_application.workspace = true
plan_core_plan.workspace = true
serde.workspace = true
serde_json.workspace = true

[lints]
workspace = true
```

Create `crates/plan/adapter/plan_source/json_file/README.md`:

```markdown
# plan_adapter_plan_source_json_file

The adapter of the port `plan_source` that reads a plan from a file of JSON. A first line that
begins with `#!` names the interpreter of the file and is left out, so a plan is an executable of
its own. An unknown field is an error.
```

Create `crates/plan/adapter/plan_source/json_file/src/argument_document/mod.rs`:

```text
use plan_core_plan::argument::Argument;
use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(tag = "variant", rename_all = "snake_case", deny_unknown_fields)]
pub enum ArgumentDocument {
    Text { text: String },
    KernelParameter { parameter_name: String },
}

impl From<ArgumentDocument> for Argument {
    fn from(document: ArgumentDocument) -> Self {
        match document {
            ArgumentDocument::Text { text } => Self::Text { text },
            ArgumentDocument::KernelParameter { parameter_name } => {
                Self::KernelParameter { parameter_name }
            }
        }
    }
}
```

Create `crates/plan/adapter/plan_source/json_file/src/error/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Read { path: String, description: String },
    Decode { path: String, description: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Read { path, description } => {
                write!(formatter, "{path} cannot be read: {description}")
            }
            Self::Decode { path, description } => {
                write!(formatter, "{path} is no plan: {description}")
            }
        }
    }
}

impl core::error::Error for Error {}
```

Create `crates/plan/adapter/plan_source/json_file/src/invocation_document/mod.rs`:

```text
use std::collections::BTreeMap;

use plan_core_plan::environment_variable::EnvironmentVariable;
use plan_core_plan::environment_variable::EnvironmentVariableParts;
use plan_core_plan::invocation::Invocation;
use plan_core_plan::invocation::InvocationParts;
use serde::Deserialize;

use crate::argument_document::ArgumentDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct InvocationDocument {
    program: String,
    #[serde(default)]
    arguments: Vec<ArgumentDocument>,
    #[serde(default)]
    environment: BTreeMap<String, String>,
}

impl From<InvocationDocument> for Invocation {
    fn from(document: InvocationDocument) -> Self {
        let InvocationDocument {
            program,
            arguments,
            environment,
        } = document;
        let mut environment_variables = Vec::new();
        for (name, value) in environment {
            let variable_parts = EnvironmentVariableParts { name, value };
            let variable = EnvironmentVariable::from(variable_parts);
            environment_variables.push(variable);
        }
        let parts = InvocationParts {
            program,
            arguments: arguments.into_iter().map(Into::into).collect(),
            environment: environment_variables,
        };
        Self::from(parts)
    }
}
```

Create `crates/plan/adapter/plan_source/json_file/src/lib.rs`:

```text
mod argument_document;
mod error;
mod invocation_document;
mod plan_document;
mod retry_document;
mod step_document;

use std::fs;
use std::path::PathBuf;

use plan_application::port::plan_source;
use plan_core_plan::plan::Plan;

pub use error::Error;
use plan_document::PlanDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PlanSource {
    path: PathBuf,
}

impl From<PathBuf> for PlanSource {
    fn from(path: PathBuf) -> Self {
        Self { path }
    }
}

impl plan_source::PlanSource for PlanSource {
    type Error = Error;

    fn try_read_plan(&self) -> Result<Plan, Self::Error> {
        let path = &self.path;
        let path_text = path.display().to_string();
        let text = fs::read_to_string(path).map_err(|source| Error::Read {
            path: path_text.clone(),
            description: source.to_string(),
        })?;
        let document_text = text
            .strip_prefix("#!")
            .and_then(|interpreted_text| interpreted_text.split_once('\n'))
            .map_or(text.as_str(), |(_, remainder)| remainder);
        let document: PlanDocument =
            serde_json::from_str(document_text).map_err(|source| Error::Decode {
                path: path_text,
                description: source.to_string(),
            })?;
        Ok(Plan::from(document))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_document_with_an_interpreter_line_decodes_into_its_plan() {
        let text = r#"#!/nix/store/plan/bin/cymenixos-plan
{"steps": [{"name": "modules", "invocation": {"program": "/bin/modprobe", "arguments": [{"variant": "text", "text": "virtio_blk"}]}}, {"name": "mount", "invocation": {"program": "/bin/mount"}, "predecessors": ["modules"], "retry": {"interval_milliseconds": 100, "time_bound_milliseconds": 5000}}], "handoff": {"program": "/bin/switch_root", "arguments": [{"variant": "kernel_parameter", "parameter_name": "init"}]}}"#;
        let document_text = text
            .split_once('\n')
            .map_or(text, |(_, remainder)| remainder);

        let document: Result<PlanDocument, serde_json::Error> = serde_json::from_str(document_text);

        let plan = document.map(Plan::from).map_err(|error| error.to_string());
        let step_names: Vec<String> = plan
            .iter()
            .flat_map(Plan::steps)
            .map(|step| step.name().to_string())
            .collect();
        assert_eq!(step_names, vec!["modules", "mount"]);
    }
}
```

Create `crates/plan/adapter/plan_source/json_file/src/plan_document/mod.rs`:

```text
use plan_core_plan::plan::Plan;
use plan_core_plan::plan::PlanParts;
use serde::Deserialize;

use crate::invocation_document::InvocationDocument;
use crate::step_document::StepDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PlanDocument {
    #[serde(default)]
    steps: Vec<StepDocument>,
    #[serde(default)]
    handoff: Option<InvocationDocument>,
    #[serde(default)]
    rescue: Option<InvocationDocument>,
}

impl From<PlanDocument> for Plan {
    fn from(document: PlanDocument) -> Self {
        let PlanDocument {
            steps,
            handoff,
            rescue,
        } = document;
        let parts = PlanParts {
            steps: steps.into_iter().map(Into::into).collect(),
            handoff: handoff.map(Into::into),
            rescue: rescue.map(Into::into),
        };
        Self::from(parts)
    }
}
```

Create `crates/plan/adapter/plan_source/json_file/src/retry_document/mod.rs`:

```text
use core::time::Duration;

use plan_core_plan::retry::Retry;
use plan_core_plan::retry::RetryParts;
use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct RetryDocument {
    interval_milliseconds: u64,
    time_bound_milliseconds: u64,
}

impl From<RetryDocument> for Retry {
    fn from(document: RetryDocument) -> Self {
        let RetryDocument {
            interval_milliseconds,
            time_bound_milliseconds,
        } = document;
        let parts = RetryParts {
            interval: Duration::from_millis(interval_milliseconds),
            time_bound: Duration::from_millis(time_bound_milliseconds),
        };
        Self::from(parts)
    }
}
```

Create `crates/plan/adapter/plan_source/json_file/src/step_document/mod.rs`:

```text
use plan_core_plan::step::Step;
use plan_core_plan::step::StepParts;
use plan_core_plan::step::name::Name;
use serde::Deserialize;

use crate::invocation_document::InvocationDocument;
use crate::retry_document::RetryDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct StepDocument {
    name: String,
    invocation: InvocationDocument,
    #[serde(default)]
    predecessors: Vec<String>,
    #[serde(default)]
    retry: Option<RetryDocument>,
}

impl From<StepDocument> for Step {
    fn from(document: StepDocument) -> Self {
        let StepDocument {
            name,
            invocation,
            predecessors,
            retry,
        } = document;
        let parts = StepParts {
            name: Name::from(name),
            invocation: invocation.into(),
            predecessors: predecessors.into_iter().map(Name::from).collect(),
            retry: retry.map(Into::into),
        };
        Self::from(parts)
    }
}
```

Create `crates/plan/adapter/process_replacement/execve/Cargo.toml`:

```text
[package]
name = "plan_adapter_process_replacement_execve"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
plan_application.workspace = true

[lints]
workspace = true
```

Create `crates/plan/adapter/process_replacement/execve/README.md`:

```markdown
# plan_adapter_process_replacement_execve

The adapter of the port `process_replacement` that replaces the running process by a program
through `execve`, so the program retains its process identifier, as the first process of the
machine needs. It returns only with the error of the replacement.
```

Create `crates/plan/adapter/process_replacement/execve/src/error/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    pub(crate) description: String,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.description)
    }
}

impl core::error::Error for Error {}
```

Create `crates/plan/adapter/process_replacement/execve/src/lib.rs`:

```text
mod error;

use core::convert::Infallible;
use std::os::unix::process::CommandExt;
use std::process;

use plan_application::command::Command;
use plan_application::port::process_replacement;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ProcessReplacement;

impl From<()> for ProcessReplacement {
    fn from((): ()) -> Self {
        Self
    }
}

impl process_replacement::ProcessReplacement for ProcessReplacement {
    type Error = Error;

    fn try_replace_process(&self, command: &Command) -> Result<Infallible, Self::Error> {
        let program = command.program();
        let arguments = command.arguments();
        let mut process_command = process::Command::new(program);
        process_command.args(arguments);
        for variable in command.environment() {
            let name = &variable.name;
            let value = &variable.value;
            process_command.env(name, value);
        }
        let source = process_command.exec();
        Err(Error {
            description: source.to_string(),
        })
    }
}
```

Create `crates/plan/adapter/program_runner/child_process/Cargo.toml`:

```text
[package]
name = "plan_adapter_program_runner_child_process"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
plan_application.workspace = true

[lints]
workspace = true
```

Create `crates/plan/adapter/program_runner/child_process/README.md`:

```markdown
# plan_adapter_program_runner_child_process

The adapter of the port `program_runner` that starts a program as a child process with its
arguments and its environment, waits until it ends, and reports its success or its status.
```

Create `crates/plan/adapter/program_runner/child_process/src/error/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    pub(crate) program: String,
    pub(crate) description: String,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self {
            program,
            description,
        } = self;
        write!(
            formatter,
            "the program {program} cannot start: {description}"
        )
    }
}

impl core::error::Error for Error {}
```

Create `crates/plan/adapter/program_runner/child_process/src/lib.rs`:

```text
mod error;

use std::process;

use plan_application::command::Command;
use plan_application::port::program_runner;
use plan_application::program_outcome::ProgramOutcome;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ProgramRunner;

impl From<()> for ProgramRunner {
    fn from((): ()) -> Self {
        Self
    }
}

impl program_runner::ProgramRunner for ProgramRunner {
    type Error = Error;

    fn try_complete_program(&self, command: &Command) -> Result<ProgramOutcome, Self::Error> {
        let program = command.program();
        let arguments = command.arguments();
        let mut process_command = process::Command::new(program);
        process_command.args(arguments);
        for variable in command.environment() {
            let name = &variable.name;
            let value = &variable.value;
            process_command.env(name, value);
        }
        let status = process_command.status().map_err(|source| Error {
            program: program.to_owned(),
            description: source.to_string(),
        })?;
        let outcome = if status.success() {
            ProgramOutcome::Success
        } else {
            ProgramOutcome::Failure {
                status_text: status.to_string(),
            }
        };
        Ok(outcome)
    }
}
```

Create `crates/plan/application/Cargo.toml`:

```text
[package]
name = "plan_application"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
plan_core_plan.workspace = true

[lints]
workspace = true
```

Create `crates/plan/application/README.md`:

```markdown
# plan_application

The use case of a plan: the `conductor` reads a plan from its source, orders its steps, resolves
every argument that names a parameter of the kernel, completes every step as a program and retries
it within its bound, replaces the process with the rescue when a step fails, and with the handoff
once every step has succeeded. It reaches the world through its driven ports: `program_runner`,
`process_replacement`, `kernel_parameter_reader`, `pause` and `plan_source`, which a
`composition` names.
```

Create `crates/plan/application/src/command/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Command {
    program: String,
    arguments: Vec<String>,
    environment: Vec<CommandVariable>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CommandVariable {
    pub name: String,
    pub value: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CommandParts {
    pub program: String,
    pub arguments: Vec<String>,
    pub environment: Vec<CommandVariable>,
}

impl From<CommandParts> for Command {
    fn from(parts: CommandParts) -> Self {
        let CommandParts {
            program,
            arguments,
            environment,
        } = parts;
        Self {
            program,
            arguments,
            environment,
        }
    }
}

impl Command {
    #[must_use]
    pub fn program(&self) -> &str {
        &self.program
    }

    #[must_use]
    pub fn arguments(&self) -> &[String] {
        &self.arguments
    }

    #[must_use]
    pub fn environment(&self) -> &[CommandVariable] {
        &self.environment
    }
}
```

Create `crates/plan/application/src/composition/mod.rs`:

```text
use crate::port::kernel_parameter_reader::KernelParameterReader;
use crate::port::pause::Pause;
use crate::port::plan_source::PlanSource;
use crate::port::process_replacement::ProcessReplacement;
use crate::port::program_runner::ProgramRunner;

pub trait Composition {
    type ProgramRunner: ProgramRunner;
    type ProcessReplacement: ProcessReplacement;
    type KernelParameterReader: KernelParameterReader;
    type Pause: Pause;
    type PlanSource: PlanSource;
}
```

Create `crates/plan/application/src/conclusion/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Conclusion {
    Completion,
}
```

Create `crates/plan/application/src/conductor/mod.rs`:

```text
use plan_core_plan::argument::Argument;
use plan_core_plan::invocation::Invocation;
use plan_core_plan::step::Step;

use crate::Error;
use crate::command::Command;
use crate::command::CommandParts;
use crate::command::CommandVariable;
use crate::composition::Composition;
use crate::conclusion::Conclusion;
use crate::kernel_parameters::KernelParameters;
use crate::port::kernel_parameter_reader::KernelParameterReader;
use crate::port::pause::Pause;
use crate::port::plan_source::PlanSource;
use crate::port::process_replacement::ProcessReplacement;
use crate::port::program_runner::ProgramRunner;
use crate::program_outcome::ProgramOutcome;

pub struct Conductor<C: Composition> {
    program_runner: C::ProgramRunner,
    process_replacement: C::ProcessReplacement,
    kernel_parameter_reader: C::KernelParameterReader,
    pause: C::Pause,
    plan_source: C::PlanSource,
}

pub struct ConductorParts<C: Composition> {
    pub program_runner: C::ProgramRunner,
    pub process_replacement: C::ProcessReplacement,
    pub kernel_parameter_reader: C::KernelParameterReader,
    pub pause: C::Pause,
    pub plan_source: C::PlanSource,
}

impl<C: Composition> From<ConductorParts<C>> for Conductor<C> {
    fn from(parts: ConductorParts<C>) -> Self {
        let ConductorParts {
            program_runner,
            process_replacement,
            kernel_parameter_reader,
            pause,
            plan_source,
        } = parts;
        Self {
            program_runner,
            process_replacement,
            kernel_parameter_reader,
            pause,
            plan_source,
        }
    }
}

impl<C: Composition> Conductor<C> {
    pub fn try_conduct_plan(&self) -> Result<Conclusion, Error> {
        let plan = self
            .plan_source
            .try_read_plan()
            .map_err(|error| Error::PlanSource {
                description: error.to_string(),
            })?;
        let ordered_steps = plan.try_order_steps().map_err(|error| Error::PlanOrder {
            description: error.to_string(),
        })?;
        for step in ordered_steps {
            let step_name = step.name().to_string();
            let command = self.try_resolve_command(step.invocation(), &step_name)?;
            let outcome = self.complete_step(step, &command);
            if let ProgramOutcome::Failure { status_text } = outcome {
                let maybe_rescue = plan.maybe_rescue();
                return self.try_rescue(maybe_rescue, step_name, status_text);
            }
        }
        match plan.maybe_handoff() {
            Some(handoff) => {
                let subject_name = "the handoff".to_owned();
                let command = self.try_resolve_command(handoff, &subject_name)?;
                Err(self.replacement_error(&command))
            }
            None => Ok(Conclusion::Completion),
        }
    }

    fn try_resolve_command(
        &self,
        invocation: &Invocation,
        subject_name: &str,
    ) -> Result<Command, Error> {
        let need = invocation
            .arguments()
            .iter()
            .any(|argument| matches!(argument, Argument::KernelParameter { .. }));
        let kernel_parameters = if need {
            self.kernel_parameter_reader
                .try_read_kernel_parameters()
                .map_err(|error| Error::KernelParameterRead {
                    description: error.to_string(),
                })?
        } else {
            KernelParameters::default()
        };
        let mut arguments = Vec::new();
        for argument in invocation.arguments() {
            let text = match argument {
                Argument::Text { text } => text.clone(),
                Argument::KernelParameter { parameter_name } => kernel_parameters
                    .maybe_value(parameter_name)
                    .map(str::to_owned)
                    .ok_or_else(|| Error::KernelParameterAbsence {
                        subject_name: subject_name.to_owned(),
                        parameter_name: parameter_name.clone(),
                    })?,
            };
            arguments.push(text);
        }
        let environment = invocation
            .environment()
            .iter()
            .map(|variable| CommandVariable {
                name: variable.name().to_owned(),
                value: variable.value().to_owned(),
            })
            .collect();
        let program = invocation.program().to_owned();
        let parts = CommandParts {
            program,
            arguments,
            environment,
        };
        Ok(Command::from(parts))
    }

    fn complete_step(&self, step: &Step, command: &Command) -> ProgramOutcome {
        let attempt_count = step
            .maybe_retry()
            .map_or(1, plan_core_plan::retry::Retry::attempt_count);
        let mut outcome = self.complete_attempt(command);
        let mut attempt = 1;
        while attempt < attempt_count && outcome != ProgramOutcome::Success {
            if let Some(retry) = step.maybe_retry() {
                let interval = retry.interval();
                self.pause.pause(interval);
            }
            outcome = self.complete_attempt(command);
            attempt += 1;
        }
        outcome
    }

    fn complete_attempt(&self, command: &Command) -> ProgramOutcome {
        match self.program_runner.try_complete_program(command) {
            Ok(outcome) => outcome,
            Err(error) => ProgramOutcome::Failure {
                status_text: error.to_string(),
            },
        }
    }

    fn try_rescue(
        &self,
        maybe_rescue: Option<&Invocation>,
        step_name: String,
        status_text: String,
    ) -> Result<Conclusion, Error> {
        match maybe_rescue {
            Some(rescue) => {
                let subject_name = "the rescue".to_owned();
                let command = self.try_resolve_command(rescue, &subject_name)?;
                Err(self.replacement_error(&command))
            }
            None => Err(Error::StepFailure {
                step_name,
                status_text,
            }),
        }
    }

    fn replacement_error(&self, command: &Command) -> Error {
        let program = command.program().to_owned();
        match self.process_replacement.try_replace_process(command) {
            Ok(never) => match never {},
            Err(error) => Error::Replacement {
                program,
                description: error.to_string(),
            },
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use core::convert::Infallible;
    use core::fmt;
    use core::time::Duration;
    use plan_core_plan::invocation::InvocationParts;
    use plan_core_plan::plan::Plan;
    use plan_core_plan::plan::PlanParts;
    use plan_core_plan::retry::Retry;
    use plan_core_plan::retry::RetryParts;
    use plan_core_plan::step::StepParts;
    use plan_core_plan::step::name::Name;
    use std::sync::Mutex;

    mod fixture {
        use super::*;

        #[derive(Debug)]
        pub struct FixtureError {
            pub description: String,
        }

        impl fmt::Display for FixtureError {
            fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
                formatter.write_str(&self.description)
            }
        }

        impl core::error::Error for FixtureError {}

        pub struct ProgramRunnerFixture {
            pub failures: Mutex<Vec<String>>,
            pub commands: Mutex<Vec<String>>,
        }

        impl ProgramRunner for ProgramRunnerFixture {
            type Error = FixtureError;

            fn try_complete_program(
                &self,
                command: &Command,
            ) -> Result<ProgramOutcome, Self::Error> {
                let line = std::iter::once(command.program())
                    .chain(command.arguments().iter().map(String::as_str))
                    .collect::<Vec<&str>>()
                    .join(" ");
                let mut commands = self.commands.lock().map_err(|error| FixtureError {
                    description: error.to_string(),
                })?;
                commands.push(line);
                let mut failures = self.failures.lock().map_err(|error| FixtureError {
                    description: error.to_string(),
                })?;
                let failure_position = failures
                    .iter()
                    .position(|program| program == command.program());
                match failure_position {
                    Some(position) => {
                        failures.remove(position);
                        Ok(ProgramOutcome::Failure {
                            status_text: "exit status: 1".to_owned(),
                        })
                    }
                    None => Ok(ProgramOutcome::Success),
                }
            }
        }

        pub struct ProcessReplacementFixture {
            pub replacements: Mutex<Vec<String>>,
        }

        impl ProcessReplacement for ProcessReplacementFixture {
            type Error = FixtureError;

            fn try_replace_process(&self, command: &Command) -> Result<Infallible, Self::Error> {
                let line = std::iter::once(command.program())
                    .chain(command.arguments().iter().map(String::as_str))
                    .collect::<Vec<&str>>()
                    .join(" ");
                let mut replacements = self.replacements.lock().map_err(|error| FixtureError {
                    description: error.to_string(),
                })?;
                replacements.push(line);
                Err(FixtureError {
                    description: "the fixture replaces no process".to_owned(),
                })
            }
        }

        pub struct KernelParameterReaderFixture {
            pub command_line: String,
        }

        impl KernelParameterReader for KernelParameterReaderFixture {
            type Error = FixtureError;

            fn try_read_kernel_parameters(&self) -> Result<KernelParameters, Self::Error> {
                let command_line = self.command_line.as_str();
                Ok(KernelParameters::from(command_line))
            }
        }

        pub struct PauseFixture {
            pub pauses: Mutex<Vec<Duration>>,
        }

        impl Pause for PauseFixture {
            fn pause(&self, duration: Duration) {
                if let Ok(mut pauses) = self.pauses.lock() {
                    pauses.push(duration);
                }
            }
        }

        pub struct PlanSourceFixture {
            pub plan: Plan,
        }

        impl PlanSource for PlanSourceFixture {
            type Error = FixtureError;

            fn try_read_plan(&self) -> Result<Plan, Self::Error> {
                let plan = self.plan.clone();
                Ok(plan)
            }
        }

        pub struct CompositionFixture;

        impl Composition for CompositionFixture {
            type ProgramRunner = ProgramRunnerFixture;
            type ProcessReplacement = ProcessReplacementFixture;
            type KernelParameterReader = KernelParameterReaderFixture;
            type Pause = PauseFixture;
            type PlanSource = PlanSourceFixture;
        }

        pub fn invocation_factory(program: &str, arguments: Vec<Argument>) -> Invocation {
            let parts = InvocationParts {
                program: program.to_owned(),
                arguments,
                environment: Vec::new(),
            };
            Invocation::from(parts)
        }

        pub fn step_factory(
            name: &str,
            program: &str,
            predecessors: &[&str],
            retry: Option<Retry>,
        ) -> Step {
            let invocation = invocation_factory(program, Vec::new());
            let predecessor_names = predecessors.iter().map(|text| Name::from(*text)).collect();
            let step_name = Name::from(name);
            let parts = StepParts {
                name: step_name,
                invocation,
                predecessors: predecessor_names,
                retry,
            };
            Step::from(parts)
        }

        pub fn conductor_factory(
            plan: Plan,
            failures: Vec<String>,
        ) -> Conductor<CompositionFixture> {
            let parts = ConductorParts {
                program_runner: ProgramRunnerFixture {
                    failures: Mutex::new(failures),
                    commands: Mutex::new(Vec::new()),
                },
                process_replacement: ProcessReplacementFixture {
                    replacements: Mutex::new(Vec::new()),
                },
                kernel_parameter_reader: KernelParameterReaderFixture {
                    command_line: "console=ttyS0 init=/nix/store/generation/activation".to_owned(),
                },
                pause: PauseFixture {
                    pauses: Mutex::new(Vec::new()),
                },
                plan_source: PlanSourceFixture { plan },
            };
            Conductor::from(parts)
        }

        pub fn plan_factory(
            steps: Vec<Step>,
            handoff: Option<Invocation>,
            rescue: Option<Invocation>,
        ) -> Plan {
            let parts = PlanParts {
                steps,
                handoff,
                rescue,
            };
            Plan::from(parts)
        }
    }

    mod helper {
        use super::*;

        pub fn recorded_lines(lines: &Mutex<Vec<String>>) -> Vec<String> {
            lines.lock().map(|guard| guard.clone()).unwrap_or_default()
        }
    }

    #[test]
    fn a_plan_completes_its_steps_in_order_and_hands_off_with_a_parameter_of_the_kernel() {
        let mount = fixture::step_factory("mount", "/bin/mount", &["modules"], None);
        let modules = fixture::step_factory("modules", "/bin/modprobe", &[], None);
        let handoff_argument = Argument::KernelParameter {
            parameter_name: "init".to_owned(),
        };
        let handoff = fixture::invocation_factory("/bin/switch_root", vec![handoff_argument]);
        let plan = fixture::plan_factory(vec![mount, modules], Some(handoff), None);
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        let commands = helper::recorded_lines(&conductor.program_runner.commands);
        let replacements = helper::recorded_lines(&conductor.process_replacement.replacements);
        assert_eq!(commands, vec!["/bin/modprobe", "/bin/mount"]);
        assert_eq!(
            replacements,
            vec!["/bin/switch_root /nix/store/generation/activation"]
        );
        assert!(matches!(outcome, Err(Error::Replacement { .. })));
    }

    #[test]
    fn a_plan_without_a_handoff_ends_in_its_completion() {
        let modules = fixture::step_factory("modules", "/bin/modprobe", &[], None);
        let plan = fixture::plan_factory(vec![modules], None, None);
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        assert_eq!(outcome, Ok(Conclusion::Completion));
    }

    #[test]
    fn a_step_that_fails_without_a_rescue_is_a_step_failure() {
        let mount = fixture::step_factory("mount", "/bin/mount", &[], None);
        let plan = fixture::plan_factory(vec![mount], None, None);
        let conductor = fixture::conductor_factory(plan, vec!["/bin/mount".to_owned()]);

        let outcome = conductor.try_conduct_plan();

        let expectation = Err(Error::StepFailure {
            step_name: "mount".to_owned(),
            status_text: "exit status: 1".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_step_that_fails_hands_the_process_to_the_rescue() {
        let mount = fixture::step_factory("mount", "/bin/mount", &[], None);
        let rescue = fixture::invocation_factory("/bin/sh", Vec::new());
        let plan = fixture::plan_factory(vec![mount], None, Some(rescue));
        let conductor = fixture::conductor_factory(plan, vec!["/bin/mount".to_owned()]);

        let outcome = conductor.try_conduct_plan();

        let replacements = helper::recorded_lines(&conductor.process_replacement.replacements);
        assert_eq!(replacements, vec!["/bin/sh"]);
        assert!(matches!(outcome, Err(Error::Replacement { .. })));
    }

    #[test]
    fn a_step_is_retried_within_its_bound_until_it_succeeds() {
        let retry_parts = RetryParts {
            interval: Duration::from_millis(100),
            time_bound: Duration::from_secs(1),
        };
        let retry = Retry::from(retry_parts);
        let mount = fixture::step_factory("mount", "/bin/mount", &[], Some(retry));
        let plan = fixture::plan_factory(vec![mount], None, None);
        let failures = vec!["/bin/mount".to_owned(), "/bin/mount".to_owned()];
        let conductor = fixture::conductor_factory(plan, failures);

        let outcome = conductor.try_conduct_plan();

        let pauses = conductor
            .pause
            .pauses
            .lock()
            .map(|guard| guard.len())
            .unwrap_or_default();
        assert_eq!(pauses, 2);
        assert_eq!(outcome, Ok(Conclusion::Completion));
    }

    #[test]
    fn a_parameter_of_the_kernel_the_command_line_lacks_is_an_error() {
        let argument = Argument::KernelParameter {
            parameter_name: "root".to_owned(),
        };
        let invocation = fixture::invocation_factory("/bin/mount", vec![argument]);
        let parts = StepParts {
            name: Name::from("mount"),
            invocation,
            predecessors: Vec::new(),
            retry: None,
        };
        let mount = Step::from(parts);
        let plan = fixture::plan_factory(vec![mount], None, None);
        let conductor = fixture::conductor_factory(plan, Vec::new());

        let outcome = conductor.try_conduct_plan();

        let expectation = Err(Error::KernelParameterAbsence {
            subject_name: "mount".to_owned(),
            parameter_name: "root".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }
}
```

Create `crates/plan/application/src/error/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    PlanSource {
        description: String,
    },
    PlanOrder {
        description: String,
    },
    KernelParameterRead {
        description: String,
    },
    KernelParameterAbsence {
        subject_name: String,
        parameter_name: String,
    },
    StepFailure {
        step_name: String,
        status_text: String,
    },
    Replacement {
        program: String,
        description: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::PlanSource { description } => {
                write!(formatter, "the plan cannot be read: {description}")
            }
            Self::PlanOrder { description } => {
                write!(
                    formatter,
                    "the steps of the plan have no order: {description}"
                )
            }
            Self::KernelParameterRead { description } => write!(
                formatter,
                "the parameters of the kernel cannot be read: {description}"
            ),
            Self::KernelParameterAbsence {
                subject_name,
                parameter_name,
            } => write!(
                formatter,
                "{subject_name} needs the parameter {parameter_name} of the kernel, and the command line of the kernel states none"
            ),
            Self::StepFailure {
                step_name,
                status_text,
            } => write!(formatter, "the step {step_name} ended with {status_text}"),
            Self::Replacement {
                program,
                description,
            } => write!(
                formatter,
                "the process cannot be replaced by {program}: {description}"
            ),
        }
    }
}

impl core::error::Error for Error {}
```

Create `crates/plan/application/src/kernel_parameters/mod.rs`:

```text
use std::collections::BTreeMap;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct KernelParameters {
    values: BTreeMap<String, String>,
}

impl From<&str> for KernelParameters {
    fn from(command_line: &str) -> Self {
        let mut values = BTreeMap::new();
        for word in command_line.split_whitespace() {
            if let Some((name, value)) = word.split_once('=') {
                let parameter_name = name.to_owned();
                let parameter_value = value.to_owned();
                values.insert(parameter_name, parameter_value);
            }
        }
        Self { values }
    }
}

impl KernelParameters {
    #[must_use]
    pub fn maybe_value(&self, parameter_name: &str) -> Option<&str> {
        self.values.get(parameter_name).map(String::as_str)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_parameter_with_a_value_is_found_by_its_name() {
        let command_line = "console=ttyS0,115200 init=/nix/store/generation/activation quiet";

        let parameters = KernelParameters::from(command_line);

        let value = parameters.maybe_value("init");
        assert_eq!(value, Some("/nix/store/generation/activation"));
    }

    #[test]
    fn a_parameter_without_a_value_has_none() {
        let command_line = "quiet";

        let parameters = KernelParameters::from(command_line);

        let value = parameters.maybe_value("quiet");
        assert_eq!(value, None);
    }
}
```

Create `crates/plan/application/src/lib.rs`:

```text
pub mod command;
pub mod composition;
pub mod conclusion;
pub mod conductor;
pub mod kernel_parameters;
pub mod port;
pub mod program_outcome;

mod error;

pub use error::Error;
```

Create `crates/plan/application/src/port/kernel_parameter_reader/mod.rs`:

```text
use crate::kernel_parameters::KernelParameters;

pub trait KernelParameterReader {
    type Error: core::error::Error;

    fn try_read_kernel_parameters(&self) -> Result<KernelParameters, Self::Error>;
}
```

Create `crates/plan/application/src/port/mod.rs`:

```text
pub mod kernel_parameter_reader;
pub mod pause;
pub mod plan_source;
pub mod process_replacement;
pub mod program_runner;
```

Create `crates/plan/application/src/port/pause/mod.rs`:

```text
use core::time::Duration;

pub trait Pause {
    fn pause(&self, duration: Duration);
}
```

Create `crates/plan/application/src/port/plan_source/mod.rs`:

```text
use plan_core_plan::plan::Plan;

pub trait PlanSource {
    type Error: core::error::Error;

    fn try_read_plan(&self) -> Result<Plan, Self::Error>;
}
```

Create `crates/plan/application/src/port/process_replacement/mod.rs`:

```text
use core::convert::Infallible;

use crate::command::Command;

pub trait ProcessReplacement {
    type Error: core::error::Error;

    fn try_replace_process(&self, command: &Command) -> Result<Infallible, Self::Error>;
}
```

Create `crates/plan/application/src/port/program_runner/mod.rs`:

```text
use crate::command::Command;
use crate::program_outcome::ProgramOutcome;

pub trait ProgramRunner {
    type Error: core::error::Error;

    fn try_complete_program(&self, command: &Command) -> Result<ProgramOutcome, Self::Error>;
}
```

Create `crates/plan/application/src/program_outcome/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum ProgramOutcome {
    Success,
    Failure { status_text: String },
}
```

Create `crates/plan/core/plan/Cargo.toml`:

```text
[package]
name = "plan_core_plan"
edition.workspace = true
version.workspace = true
publish.workspace = true

[lints]
workspace = true
```

Create `crates/plan/core/plan/README.md`:

```markdown
# plan_core_plan

The domain of a plan: its steps, each an invocation of a program with its arguments, its
environment, the steps it follows and its retry; the handoff that replaces the process once every
step has succeeded; and the rescue that replaces it when a step fails. A plan orders its steps by
the steps each follows, and refuses a step named twice, a predecessor that no step names, and a
cycle. The layer is the domain, and it declares no port.
```

Create `crates/plan/core/plan/src/argument/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Argument {
    Text { text: String },
    KernelParameter { parameter_name: String },
}
```

Create `crates/plan/core/plan/src/environment_variable/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnvironmentVariable {
    name: String,
    value: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnvironmentVariableParts {
    pub name: String,
    pub value: String,
}

impl From<EnvironmentVariableParts> for EnvironmentVariable {
    fn from(parts: EnvironmentVariableParts) -> Self {
        let EnvironmentVariableParts { name, value } = parts;
        Self { name, value }
    }
}

impl EnvironmentVariable {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn value(&self) -> &str {
        &self.value
    }
}
```

Create `crates/plan/core/plan/src/error/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    StepDuplicate {
        step_name: String,
    },
    PredecessorAbsence {
        step_name: String,
        predecessor_name: String,
    },
    Cycle {
        step_names: Vec<String>,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::StepDuplicate { step_name } => {
                write!(formatter, "the plan names the step {step_name} twice")
            }
            Self::PredecessorAbsence {
                step_name,
                predecessor_name,
            } => write!(
                formatter,
                "the step {step_name} follows the step {predecessor_name}, which the plan does not name"
            ),
            Self::Cycle { step_names } => {
                let joined_names = step_names.join(", ");
                write!(
                    formatter,
                    "the steps {joined_names} follow each other in a cycle"
                )
            }
        }
    }
}

impl core::error::Error for Error {}
```

Create `crates/plan/core/plan/src/invocation/mod.rs`:

```text
use crate::argument::Argument;
use crate::environment_variable::EnvironmentVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Invocation {
    program: String,
    arguments: Vec<Argument>,
    environment: Vec<EnvironmentVariable>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InvocationParts {
    pub program: String,
    pub arguments: Vec<Argument>,
    pub environment: Vec<EnvironmentVariable>,
}

impl From<InvocationParts> for Invocation {
    fn from(parts: InvocationParts) -> Self {
        let InvocationParts {
            program,
            arguments,
            environment,
        } = parts;
        Self {
            program,
            arguments,
            environment,
        }
    }
}

impl Invocation {
    #[must_use]
    pub fn program(&self) -> &str {
        &self.program
    }

    #[must_use]
    pub fn arguments(&self) -> &[Argument] {
        &self.arguments
    }

    #[must_use]
    pub fn environment(&self) -> &[EnvironmentVariable] {
        &self.environment
    }
}
```

Create `crates/plan/core/plan/src/lib.rs`:

```text
pub mod argument;
pub mod environment_variable;
pub mod invocation;
pub mod plan;
pub mod retry;
pub mod step;

mod error;

pub use error::Error;
```

Create `crates/plan/core/plan/src/plan/mod.rs`:

```text
use std::collections::BTreeMap;
use std::collections::BTreeSet;

use crate::Error;
use crate::invocation::Invocation;
use crate::step::Step;
use crate::step::name::Name;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Plan {
    steps: Vec<Step>,
    handoff: Option<Invocation>,
    rescue: Option<Invocation>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PlanParts {
    pub steps: Vec<Step>,
    pub handoff: Option<Invocation>,
    pub rescue: Option<Invocation>,
}

impl From<PlanParts> for Plan {
    fn from(parts: PlanParts) -> Self {
        let PlanParts {
            steps,
            handoff,
            rescue,
        } = parts;
        Self {
            steps,
            handoff,
            rescue,
        }
    }
}

impl Plan {
    #[must_use]
    pub fn steps(&self) -> &[Step] {
        &self.steps
    }

    #[must_use]
    pub fn maybe_handoff(&self) -> Option<&Invocation> {
        self.handoff.as_ref()
    }

    #[must_use]
    pub fn maybe_rescue(&self) -> Option<&Invocation> {
        self.rescue.as_ref()
    }

    pub fn try_order_steps(&self) -> Result<Vec<&Step>, Error> {
        let mut known_names: BTreeSet<&Name> = BTreeSet::new();
        for step in &self.steps {
            let step_name = step.name();
            let novelty = known_names.insert(step_name);
            if !novelty {
                let duplicate_name = step_name.to_string();
                return Err(Error::StepDuplicate {
                    step_name: duplicate_name,
                });
            }
        }
        for step in &self.steps {
            for predecessor in step.predecessors() {
                let presence = known_names.contains(predecessor);
                if !presence {
                    let step_name = step.name().to_string();
                    let predecessor_name = predecessor.to_string();
                    return Err(Error::PredecessorAbsence {
                        step_name,
                        predecessor_name,
                    });
                }
            }
        }
        let mut publications: BTreeMap<&Name, &Step> = BTreeMap::new();
        let mut ordered_steps: Vec<&Step> = Vec::new();
        loop {
            let creation_count = ordered_steps.len();
            for step in &self.steps {
                let step_name = step.name();
                let publication = publications.contains_key(step_name);
                let readiness = step
                    .predecessors()
                    .iter()
                    .all(|predecessor| publications.contains_key(predecessor));
                if !publication && readiness {
                    publications.insert(step_name, step);
                    ordered_steps.push(step);
                }
            }
            let ordered_count = ordered_steps.len();
            let step_count = self.steps.len();
            if ordered_count == step_count {
                return Ok(ordered_steps);
            }
            if ordered_count == creation_count {
                let step_names = self
                    .steps
                    .iter()
                    .filter(|step| !publications.contains_key(step.name()))
                    .map(|step| step.name().to_string())
                    .collect();
                return Err(Error::Cycle { step_names });
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::invocation::InvocationParts;
    use crate::step::StepParts;

    mod fixture {
        use super::*;

        pub fn step_factory(name: &str, predecessors: &[&str]) -> Step {
            let invocation_parts = InvocationParts {
                program: "/bin/true".to_owned(),
                arguments: Vec::new(),
                environment: Vec::new(),
            };
            let invocation = Invocation::from(invocation_parts);
            let predecessor_names = predecessors.iter().map(|text| Name::from(*text)).collect();
            let step_name = Name::from(name);
            let parts = StepParts {
                name: step_name,
                invocation,
                predecessors: predecessor_names,
                retry: None,
            };
            Step::from(parts)
        }

        pub fn plan_factory(steps: Vec<Step>) -> Plan {
            let parts = PlanParts {
                steps,
                handoff: None,
                rescue: None,
            };
            Plan::from(parts)
        }
    }

    #[test]
    fn a_step_follows_its_predecessors_whatever_their_order_in_the_plan() {
        let mount = fixture::step_factory("mount", &["modules"]);
        let modules = fixture::step_factory("modules", &[]);
        let plan = fixture::plan_factory(vec![mount, modules]);

        let ordered_steps = plan.try_order_steps();

        let ordered_names: Vec<String> = ordered_steps
            .iter()
            .flatten()
            .map(|step| step.name().to_string())
            .collect();
        assert_eq!(ordered_names, vec!["modules", "mount"]);
    }

    #[test]
    fn a_step_named_twice_is_an_error() {
        let first = fixture::step_factory("mount", &[]);
        let second = fixture::step_factory("mount", &[]);
        let plan = fixture::plan_factory(vec![first, second]);

        let outcome = plan.try_order_steps();

        let expectation = Err(Error::StepDuplicate {
            step_name: "mount".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_predecessor_no_step_names_is_an_error() {
        let mount = fixture::step_factory("mount", &["unlock"]);
        let plan = fixture::plan_factory(vec![mount]);

        let outcome = plan.try_order_steps();

        let expectation = Err(Error::PredecessorAbsence {
            step_name: "mount".to_owned(),
            predecessor_name: "unlock".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn steps_that_follow_each_other_are_a_cycle() {
        let alpha = fixture::step_factory("alpha", &["beta"]);
        let beta = fixture::step_factory("beta", &["alpha"]);
        let gamma = fixture::step_factory("gamma", &[]);
        let plan = fixture::plan_factory(vec![alpha, beta, gamma]);

        let outcome = plan.try_order_steps();

        let expectation = Err(Error::Cycle {
            step_names: vec!["alpha".to_owned(), "beta".to_owned()],
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_plan_yields_its_handoff_and_its_rescue() {
        let plan = fixture::plan_factory(Vec::new());

        let handoff = plan.maybe_handoff();
        let rescue = plan.maybe_rescue();

        assert_eq!(handoff, None);
        assert_eq!(rescue, None);
    }
}
```

Create `crates/plan/core/plan/src/retry/mod.rs`:

```text
use core::time::Duration;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Retry {
    interval: Duration,
    time_bound: Duration,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct RetryParts {
    pub interval: Duration,
    pub time_bound: Duration,
}

impl From<RetryParts> for Retry {
    fn from(parts: RetryParts) -> Self {
        let RetryParts {
            interval,
            time_bound,
        } = parts;
        Self {
            interval,
            time_bound,
        }
    }
}

impl Retry {
    #[must_use]
    pub fn interval(&self) -> Duration {
        self.interval
    }

    #[must_use]
    pub fn attempt_count(&self) -> u128 {
        let interval_nanoseconds = self.interval.as_nanos().max(1);
        let bound_nanoseconds = self.time_bound.as_nanos();
        let attempt_count = bound_nanoseconds / interval_nanoseconds;
        attempt_count.max(1)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_retry_attempts_as_often_as_its_interval_fits_into_its_time_bound() {
        let parts = RetryParts {
            interval: Duration::from_millis(100),
            time_bound: Duration::from_secs(2),
        };

        let retry = Retry::from(parts);

        let attempt_count = retry.attempt_count();
        assert_eq!(attempt_count, 20);
    }

    #[test]
    fn a_retry_attempts_at_least_once() {
        let parts = RetryParts {
            interval: Duration::from_secs(5),
            time_bound: Duration::from_secs(1),
        };

        let retry = Retry::from(parts);

        let attempt_count = retry.attempt_count();
        assert_eq!(attempt_count, 1);
    }

    #[test]
    fn a_retry_yields_its_interval() {
        let interval = Duration::from_millis(250);
        let parts = RetryParts {
            interval,
            time_bound: Duration::from_secs(1),
        };

        let retry = Retry::from(parts);

        let retry_interval = retry.interval();
        assert_eq!(retry_interval, interval);
    }
}
```

Create `crates/plan/core/plan/src/step/mod.rs`:

```text
pub mod name;

use crate::invocation::Invocation;
use crate::retry::Retry;
use name::Name;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Step {
    name: Name,
    invocation: Invocation,
    predecessors: Vec<Name>,
    retry: Option<Retry>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StepParts {
    pub name: Name,
    pub invocation: Invocation,
    pub predecessors: Vec<Name>,
    pub retry: Option<Retry>,
}

impl From<StepParts> for Step {
    fn from(parts: StepParts) -> Self {
        let StepParts {
            name,
            invocation,
            predecessors,
            retry,
        } = parts;
        Self {
            name,
            invocation,
            predecessors,
            retry,
        }
    }
}

impl Step {
    #[must_use]
    pub fn name(&self) -> &Name {
        &self.name
    }

    #[must_use]
    pub fn invocation(&self) -> &Invocation {
        &self.invocation
    }

    #[must_use]
    pub fn predecessors(&self) -> &[Name] {
        &self.predecessors
    }

    #[must_use]
    pub fn maybe_retry(&self) -> Option<&Retry> {
        self.retry.as_ref()
    }
}
```

Create `crates/plan/core/plan/src/step/name/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Name {
    text: String,
}

impl From<String> for Name {
    fn from(text: String) -> Self {
        Self { text }
    }
}

impl From<&str> for Name {
    fn from(text: &str) -> Self {
        let owned_text = text.to_owned();
        Self { text: owned_text }
    }
}

impl fmt::Display for Name {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_name_displays_its_text() {
        let text = "root_mount";

        let name = Name::from(text);

        let display = name.to_string();
        assert_eq!(display, text);
    }
}
```

Create `crates/plan/presentation/command_line/Cargo.toml`:

```text
[package]
name = "plan_presentation_command_line"
edition.workspace = true
version.workspace = true
publish.workspace = true

[[bin]]
name = "cymenixos-plan"
path = "src/main.rs"

[dependencies]
clap.workspace = true
plan_adapter_kernel_parameter_reader_proc_file_system.workspace = true
plan_adapter_pause_thread.workspace = true
plan_adapter_plan_source_json_file.workspace = true
plan_adapter_process_replacement_execve.workspace = true
plan_adapter_program_runner_child_process.workspace = true
plan_application.workspace = true

[lints]
workspace = true
```

Create `crates/plan/presentation/command_line/README.md`:

```markdown
# plan_presentation_command_line

The program `cymenixos-plan`. It receives the path of a plan, composes the adapters of the family
`plan`, follows the plan through the conductor, and ends with the status 0 once a plan without a
handoff is complete; every error reaches the standard error with its reason.
```

Create `crates/plan/presentation/command_line/src/arguments/mod.rs`:

```text
use std::path::PathBuf;

use clap::Parser;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Parser)]
#[command(
    name = "cymenixos-plan",
    about = "Follows a plan of steps, then hands the process off"
)]
pub struct Arguments {
    plan_path: PathBuf,
}

impl Arguments {
    pub fn plan_path(&self) -> &PathBuf {
        &self.plan_path
    }
}
```

Create `crates/plan/presentation/command_line/src/composition/mod.rs`:

```text
use plan_application::composition;

pub struct Composition;

impl composition::Composition for Composition {
    type ProgramRunner = plan_adapter_program_runner_child_process::ProgramRunner;
    type ProcessReplacement = plan_adapter_process_replacement_execve::ProcessReplacement;
    type KernelParameterReader =
        plan_adapter_kernel_parameter_reader_proc_file_system::KernelParameterReader;
    type Pause = plan_adapter_pause_thread::Pause;
    type PlanSource = plan_adapter_plan_source_json_file::PlanSource;
}
```

Create `crates/plan/presentation/command_line/src/main.rs`:

```text
mod arguments;
mod composition;
mod program;

use std::process::ExitCode;

use clap::Parser;

fn main() -> ExitCode {
    let arguments = arguments::Arguments::parse();
    let program = program::Program::from(arguments);
    program.exit_code()
}
```

Create `crates/plan/presentation/command_line/src/program/mod.rs`:

```text
use std::process::ExitCode;

use plan_application::conclusion::Conclusion;
use plan_application::conductor::Conductor;
use plan_application::conductor::ConductorParts;

use crate::arguments::Arguments;
use crate::composition::Composition;

pub struct Program {
    conductor: Conductor<Composition>,
}

impl From<Arguments> for Program {
    fn from(arguments: Arguments) -> Self {
        let plan_path = arguments.plan_path().clone();
        let parts = ConductorParts {
            program_runner: ().into(),
            process_replacement: ().into(),
            kernel_parameter_reader: ().into(),
            pause: ().into(),
            plan_source: plan_path.into(),
        };
        let conductor = Conductor::from(parts);
        Self { conductor }
    }
}

impl Program {
    pub fn exit_code(&self) -> ExitCode {
        match self.conductor.try_conduct_plan() {
            Ok(Conclusion::Completion) => ExitCode::SUCCESS,
            Err(error) => {
                eprintln!("cymenixos-plan: {error}");
                ExitCode::FAILURE
            }
        }
    }
}
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet crates nix docs flake.nix Cargo.toml Cargo.lock && alejandra --check crates nix docs flake.nix Cargo.toml Cargo.lock`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add crates nix docs flake.nix Cargo.toml Cargo.lock && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 72 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add crates nix docs flake.nix Cargo.toml Cargo.lock
git commit --message "feat(plan): the executor of plans in Rust, with the gates rust, clippy and rustfmt"
```

### Task 2: The packages of concepts of a machine

**Files:**
- Create: `default.nix` and `README.md` below `core/process`, `core/startup`, `core/services`, `core/storage`, `core/identity`, `core/hardware`, `core/generation`, and `core/generation/tests/{default.nix,README.md}`
- Modify: `core/default.nix`, `core/README.md`, `nix/flake/checks/default.nix` (replace each whole)

**Interfaces:**
- Consumes: `core.module_system`, `core.authority`.
- Produces, every package with its `ports`, its `structures` and its `extension` of the machine:
  - `process`: the structures `argument`, `invocation`, `retry`, `step` and `plan`, and `text_argument`, `kernel_parameter_argument`, `invocation program arguments` and `step name invocation declaration`.
  - `startup`: the ports `startup.kernel` (receives `{ parameters }`, offers `image`, `modules`, `version`, `parameters`), `startup.initramfs` (depends on the kernel, receives `{ modules; steps; }`, offers `image`) and `startup.bootloader` (setting `menu_timeout`, offers `menu_path`, `menu_header`, `entry_template` with `@title@`, `@kernel@`, `@initramfs@`, `@parameters@`); the extension `startup`, an option of `{ bootloader; kernel; initramfs; }`.
  - `services`: `services.service_manager` (receives `{ services; start_steps; }`, offers `init_program`), `services.terminal_login` (setting `terminals`), `services.device_manager`; the extension `services`.
  - `storage`: `storage.file_system` (settings `mount_point`, `label`); the extension `storage` with its `root`.
  - `identity`: the port `identity` (setting `host_name`); the extension `identity`.
  - `hardware`: `hardware.model`; the extension `hardware` with its `firmware` and its `model`.
  - `generation`: the port `generation`, which depends on the kernel, the initramfs and the service manager, receives `{ configuration_files = [{ path; source; }]; steps; }` and offers `path`, `kernel`, `initramfs`, `parameters`; the extension `generation`.

- [ ] **Step 1: Write the cases first**

Create `core/generation/tests/README.md`:

```markdown
# The cases of the packages of concepts

Every case composes the packages of concepts of a machine or builds a value of them and compares
its outcome with its expectation.
```

Create `core/generation/tests/default.nix`:

```nix
{core}: let
  inherit (core) composition generation hardware identity process services startup storage;
  domain = composition {
    machine_extensions = [
      startup.extension
      services.extension
      storage.extension
      identity.extension
      hardware.extension
      generation.extension
    ];
  };
in [
  {
    name = "the extensions of the concepts compose the machine without declaration errors";
    outcome = domain.declaration_errors;
    expectation = [];
  }
  {
    name = "the machine gains its startup, services, storage, identity, hardware and generation";
    outcome = builtins.attrNames domain.machine.fields;
    expectation = ["accounts" "authorization" "generation" "hardware" "identity" "services" "startup" "storage"];
  }
  {
    name = "the generation depends on the kernel, the initramfs and the service manager";
    outcome = builtins.attrNames generation.ports.generation.dependencies;
    expectation = ["initramfs" "kernel" "service_manager"];
  }
  {
    name = "a step of a process states its name, its invocation and its declaration";
    outcome = process.step "root" (process.invocation "/bin/mount" ["/dev/vda"]) {predecessors = ["devices"];};
    expectation = {
      name = "root";
      invocation = {
        program = "/bin/mount";
        arguments = [
          {
            variant = "text";
            text = "/dev/vda";
          }
        ];
      };
      predecessors = ["devices"];
    };
  }
  {
    name = "a step conforms to the structure of a step";
    outcome = core.module_system.type.errors {
      type = process.structures.step;
      value = process.step "root" (process.invocation "/bin/mount" []) {};
    };
    expectation = [];
  }
]
```

Replace the whole content of `nix/flake/checks/default.nix` with:

```nix
{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "crates" "docs" "nix"]);
  };
  core = import ../../../core;
  inherit (core) module_system;
  plan = callPackage ../packages/plan {};
  module_system_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
  core_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit core;}) [
    "core/authority"
    "core/authentication"
    "core/permission"
    "core/composition"
    "application/machine_assembly"
    "application/environment_assembly"
    "core/generation"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  clippy = callPackage ./clippy {inherit plan;};
  evaluation = callPackage ./evaluation {cases = module_system_cases ++ core_cases;};
  rust = plan;
  rustfmt = callPackage ./rustfmt {inherit source;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 1, with `error: attribute 'startup' missing`.

- [ ] **Step 3: Write the implementation**

Create `core/process/README.md`:

```markdown
# Process

What a machine starts: an `invocation` of a program with its `arguments`, each a text or a
parameter of the kernel, and its `environment`; a `step`, an invocation with the steps it follows
and its `retry`; and a `plan` of steps with the `handoff` that replaces the process once every
step has succeeded and the `rescue` that replaces it when a step fails. The executor of plans
follows a plan, and every adapter that works early, starts the system or activates a generation
contributes its steps.
```

Create `core/process/default.nix`:

```nix
{module_system}: let
  inherit (module_system) structure type;
  argument = structure.closed "argument" {
    variant = structure.field (type.enumeration ["text" "kernel_parameter"]) {};
    text = structure.field (type.option type.text) {default = null;};
    parameter_name = structure.field (type.option type.text) {default = null;};
  };
  invocation = structure.closed "invocation" {
    program = structure.field type.text {};
    arguments = structure.field (type.list argument) {default = [];};
    environment = structure.field (type.map type.text) {default = {};};
  };
  retry = structure.closed "retry" {
    interval_milliseconds = structure.field type.integer {};
    time_bound_milliseconds = structure.field type.integer {};
  };
  step = structure.closed "step" {
    name = structure.field type.text {};
    invocation = structure.field invocation {};
    predecessors = structure.field (type.list type.text) {default = [];};
    retry = structure.field (type.option retry) {default = null;};
  };
  plan = structure.closed "plan" {
    steps = structure.field (type.list step) {default = [];};
    handoff = structure.field (type.option invocation) {default = null;};
    rescue = structure.field (type.option invocation) {default = null;};
  };
  text_argument = text: {
    variant = "text";
    inherit text;
  };
in {
  structures = {inherit argument invocation retry step plan;};
  inherit text_argument;
  kernel_parameter_argument = parameter_name: {
    variant = "kernel_parameter";
    inherit parameter_name;
  };
  invocation = program: arguments: {
    inherit program;
    arguments = map text_argument arguments;
  };
  step = name: invocation_value: declaration:
    {
      inherit name;
      invocation = invocation_value;
    }
    // declaration;
}
```

Create `core/startup/README.md`:

```markdown
# Startup

The start of a machine. The port `startup.kernel` receives parameters of its command line and
offers its image, its modules, its version and its parameters. The port `startup.initramfs`
depends on the kernel, receives the early work of other ports, the modules to load and the steps
to follow before the root is mounted, and offers its image. The port `startup.bootloader` offers
the path of its menu, the header of the menu and the template of an entry, whose placeholders
`@title@`, `@kernel@`, `@initramfs@` and `@parameters@` a transition fills for every generation.
The extension adds `startup`, an option, since a machine that a host starts has none.
```

Create `core/startup/default.nix`:

```nix
{
  module_system,
  authority,
  process,
}: let
  inherit (module_system) cost port structure type;
  early_work = structure.closed "early work" {
    modules = structure.field (type.list type.text) {default = [];};
    steps = structure.field (type.list process.structures.step) {default = [];};
  };
  kernel_parameters = structure.closed "kernel parameters" {
    parameters = structure.field (type.list type.text) {default = [];};
  };
  kernel = port {
    name = "startup.kernel";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
    reception = kernel_parameters;
    interface = structure.closed "kernel interface" {
      image = structure.field type.text {};
      modules = structure.field type.derivation {};
      version = structure.field type.text {};
      parameters = structure.field (type.list type.text) {};
    };
  };
  initramfs = port {
    name = "startup.initramfs";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
    dependencies = {kernel = type.adapter kernel;};
    reception = early_work;
    interface = structure.closed "initramfs interface" {
      image = structure.field type.text {};
    };
  };
  bootloader = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    markers = [authority.machine_marker];
    settings = structure.closed "bootloader settings" {
      menu_timeout = structure.field type.integer {default = 5;};
    };
    interface = structure.closed "bootloader interface" {
      menu_path = structure.field type.text {};
      menu_header = structure.field type.text {};
      entry_template = structure.field type.text {};
    };
  };
  startup = structure.closed "startup" {
    bootloader = structure.field (type.option (type.adapter bootloader)) {default = null;};
    kernel = structure.field (type.adapter kernel) {};
    initramfs = structure.field (type.adapter initramfs) {};
  };
in {
  ports = {inherit kernel initramfs bootloader;};
  structures = {inherit early_work kernel_parameters startup;};
  extension.fields.startup = structure.field (type.option startup) {default = null;};
}
```

Create `core/services/README.md`:

```markdown
# Services

The services of a machine. The port `services.service_manager` receives the work of the system,
its `services` and the `start_steps` that run once while the system starts, and offers the
program that becomes the first process. `services.terminal_login` offers a login on every
terminal it names, and `services.device_manager` retains the devices of the machine. The extension
adds `services`, an option.
```

Create `core/services/default.nix`:

```nix
{
  module_system,
  authority,
  process,
}: let
  inherit (module_system) cost port structure type;
  service = structure.closed "service" {
    name = structure.field type.text {};
    invocation = structure.field process.structures.invocation {};
  };
  system_work = structure.closed "system work" {
    services = structure.field (type.list service) {default = [];};
    start_steps = structure.field (type.list process.structures.step) {default = [];};
  };
  service_manager = port {
    name = "services.service_manager";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
    reception = system_work;
    interface = structure.closed "service manager interface" {
      init_program = structure.field type.text {};
    };
  };
  terminal_login = port {
    name = "services.terminal_login";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    settings = structure.closed "terminal login settings" {
      terminals = structure.field (type.list type.text) {default = ["tty1"];};
    };
  };
  device_manager = port {
    name = "services.device_manager";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
  };
  services = structure.closed "services" {
    service_manager = structure.field (type.adapter service_manager) {};
    terminal_login = structure.field (type.option (type.adapter terminal_login)) {default = null;};
    device_manager = structure.field (type.option (type.adapter device_manager)) {default = null;};
  };
in {
  ports = {inherit service_manager terminal_login device_manager;};
  structures = {inherit service system_work services;};
  extension.fields.services = structure.field (type.option services) {default = null;};
}
```

Create `core/storage/README.md`:

```markdown
# Storage

The storage of a machine. The port `storage.file_system` states its mount point and its label;
replacing its adapter or changing its label costs an installation. The extension adds `storage`,
an option, with its `root`. The graph of disks, partitions, encryption, volumes and pools joins
this package with the milestone of storage.
```

Create `core/storage/default.nix`:

```nix
{
  module_system,
  authority,
}: let
  inherit (module_system) cost port structure type;
  file_system = port {
    name = "storage.file_system";
    adapter_cost = cost.installation;
    markers = [authority.machine_marker];
    settings = structure.closed "file system settings" {
      mount_point = structure.field type.text {cost = cost.reboot;};
      label = structure.field type.text {cost = cost.installation;};
    };
  };
  storage = structure.closed "storage" {
    root = structure.field (type.adapter file_system) {};
  };
in {
  ports = {inherit file_system;};
  structures = {inherit storage;};
  extension.fields.storage = structure.field (type.option storage) {default = null;};
}
```

Create `core/identity/README.md`:

```markdown
# Identity

The identity of a machine: the port `identity` states its host name. The extension adds
`identity`, an option.
```

Create `core/identity/default.nix`:

```nix
{
  module_system,
  authority,
}: let
  inherit (module_system) cost port structure type;
  identity = port {
    name = "identity";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    settings = structure.closed "identity settings" {
      host_name = structure.field type.text {};
    };
  };
in {
  ports = {inherit identity;};
  extension.fields.identity = structure.field (type.option (type.adapter identity)) {default = null;};
}
```

Create `core/hardware/README.md`:

```markdown
# Hardware

The hardware of a machine: its `firmware`, a fact and never a choice, `host` for a machine a host
starts, and its `model`, the port `hardware.model`, whose adapter contributes what its devices
need, such as the modules of the kernel its storage needs early. The extension adds `hardware`,
an option.
```

Create `core/hardware/default.nix`:

```nix
{
  module_system,
  authority,
}: let
  inherit (module_system) cost port structure type;
  model = port {
    name = "hardware.model";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
  };
  hardware = structure.closed "hardware" {
    firmware = structure.field (type.enumeration ["bios" "uefi" "libreboot" "raspberry_pi" "host"]) {};
    model = structure.field (type.option (type.adapter model)) {default = null;};
  };
in {
  ports = {inherit model;};
  structures = {inherit hardware;};
  extension.fields.hardware = structure.field (type.option hardware) {default = null;};
}
```

Create `core/generation/README.md`:

```markdown
# Generation

A generation is what a machine boots and a transition activates. The port `generation` depends on
the kernel, the initramfs and the service manager, receives the work of the activation, its
`configuration_files` and its `steps`, and offers its path, the image of its kernel, the image of
its initramfs and the parameters of the kernel its boot entry states. The extension adds
`generation`, an option, which a platform fills with its own adapter.
```

Create `core/generation/default.nix`:

```nix
{
  module_system,
  authority,
  process,
  startup,
  services,
}: let
  inherit (module_system) cost port structure type;
  configuration_file = structure.closed "configuration file" {
    path = structure.field type.text {};
    source = structure.field type.text {};
  };
  activation_work = structure.closed "activation work" {
    configuration_files = structure.field (type.list configuration_file) {default = [];};
    steps = structure.field (type.list process.structures.step) {default = [];};
  };
  generation = port {
    name = "generation";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    dependencies = {
      kernel = type.adapter startup.ports.kernel;
      initramfs = type.adapter startup.ports.initramfs;
      service_manager = type.adapter services.ports.service_manager;
    };
    reception = activation_work;
    interface = structure.closed "generation interface" {
      path = structure.field type.text {};
      kernel = structure.field type.text {};
      initramfs = structure.field type.text {};
      parameters = structure.field (type.list type.text) {};
    };
  };
in {
  ports = {inherit generation;};
  structures = {inherit configuration_file activation_work;};
  extension.fields.generation = structure.field (type.option (type.adapter generation)) {default = null;};
}
```

Replace the whole content of `core/default.nix` with:

```nix
let
  module_system = import ./module_system;
  authority = import ./authority {inherit module_system;};
  error = import ./error {inherit module_system;};
  authentication = import ./authentication {inherit module_system authority;};
  permission = import ./permission {inherit module_system authentication error;};
  account = import ./account {inherit module_system;};
  composition = import ./composition {inherit module_system authority account permission error;};
  process = import ./process {inherit module_system;};
  startup = import ./startup {inherit module_system authority process;};
  services = import ./services {inherit module_system authority process;};
  storage = import ./storage {inherit module_system authority;};
  identity = import ./identity {inherit module_system authority;};
  hardware = import ./hardware {inherit module_system authority;};
  generation = import ./generation {inherit module_system authority process startup services;};
in {
  inherit module_system authority error authentication permission account composition process startup services storage identity hardware generation;
}
```

Replace the whole content of `core/README.md` with:

```markdown
# Core

The domain. `module_system` knows no machine; beside it, the general domain applies to every
machine: `authority`, `error`, `authentication`, `permission`, `account` and `composition`,
which composes `machine` and `environment` from the packages of concepts. The packages of
concepts are `process`, `startup`, `services`, `storage`, `identity`, `hardware` and
`generation`, each with its ports, its structures and its extension of the machine.
`default.nix` gathers them into the value `core`. The code below `core` reaches `builtins` alone.
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet core nix && alejandra --check core nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 77 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add core nix
git commit --message "feat(core): the packages of concepts of a machine, from its start to its generation"
```

### Task 3: The adapters and the platform Linux

**Files:**
- Create: `platform/linux/{default.nix,README.md}`, `platform/linux/{plan_file,disk_image,tests}/{default.nix,README.md}`, and `default.nix` and `README.md` of every adapter below `adapter`: `kernel/linux`, `initramfs/cpio`, `bootloader/grub_libreboot`, `service_manager/runit`, `terminal_login/agetty`, `device_manager/eudev`, `file_system/ext4`, `identity/linux`, `hardware_model/qemu`, `generation/linux`
- Modify: `flake.nix`, `nix/flake/checks/default.nix` (replace each whole)

**Interfaces:**
- Consumes: `core` with its packages of concepts, the package `plan`.
- Produces:
  - Every adapter is `import adapter/<port>/<tool> { core; packages; plan_file; }`, its arguments being the value `core`, the package set of nixpkgs and the writer of plan files.
  - `platform/linux { core, packages }` yields `adapters.<port>.<tool>` for every directory below `adapter`, `domain`, `plan_program`, `disk_image { generation, bootloader, label, size }`, and `machine configuration`, which assembles the configuration with the adapter `generation.linux` and yields `{ errors; }`, or `{ errors = []; outcome; generation; bootloader; }` with the interfaces of the generation and of the bootloader.
  - `plan_file.executable name plan`, an executable file whose first line names `cymenixos-plan` and whose rest is the plan as JSON without absent values, and `plan_file.program`.
  - The initramfs `cpio` names its steps `mount_points`, `devices`, `processes`, `system` and `modules`, and the generation `linux` names `runtime` and `configuration`; a contributed step follows the names it needs.
  - The gate `evaluation` also runs the cases of the platform, and the aggregator of the gates receives `packages`.

- [ ] **Step 1: Write the cases first**

Create `platform/linux/tests/README.md`:

```markdown
# The cases of the platform Linux

Every case assembles a machine of the platform and compares its outcome with its expectation.
```

Create `platform/linux/tests/default.nix`:

```nix
{
  core,
  platform,
}: let
  inherit (platform) adapters;
  configuration = {
    hardware = {
      firmware = "libreboot";
      model = adapters.hardware_model.qemu {};
    };
    startup = {
      bootloader = adapters.bootloader.grub_libreboot {menu_timeout = 1;};
      kernel = adapters.kernel.linux {};
      initramfs = adapters.initramfs.cpio {};
    };
    services = {
      service_manager = adapters.service_manager.runit {};
      terminal_login = adapters.terminal_login.agetty {terminals = ["ttyS0"];};
    };
    storage.root = adapters.file_system.ext4 {
      mount_point = "/";
      label = "root";
    };
    identity = adapters.identity.linux {host_name = "cymenixos";};
  };
  machine = platform.machine configuration;
in [
  {
    name = "a machine of the platform Linux assembles without errors";
    outcome = map core.error.description machine.errors;
    expectation = [];
  }
  {
    name = "the boot entry of a generation states the parameters of its hardware and the init of its activation";
    outcome = map (parameter: builtins.substring 0 5 parameter) machine.generation.parameters;
    expectation = ["conso" "init="];
  }
  {
    name = "the menu of the GRUB of Libreboot retains the graphics mode of the payload";
    outcome = builtins.match ".*set gfxpayload=keep.*" machine.bootloader.entry_template != null;
    expectation = true;
  }
  {
    name = "services without a service manager miss a field";
    outcome = (platform.machine (configuration // {services = {terminal_login = adapters.terminal_login.agetty {};};})).errors;
    expectation = [
      {
        variant = "missing_field";
        path = ["services" "service_manager"];
        structure_name = "services";
      }
    ];
  }
  {
    name = "a location of the kernel refuses a bootloader";
    outcome = map (entry: entry.variant) (platform.machine (configuration // {startup = configuration.startup // {kernel = adapters.bootloader.grub_libreboot {};};})).errors;
    expectation = ["port_mismatch"];
  }
]
```

Replace the whole content of `flake.nix` with:

```nix
{
  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://cache.nixos-cuda.org"
      "https://hyprland.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    ];
  };
  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };
    wootswitch = {
      url = "github:clemenscodes/wootswitch";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    hyprhook = {
      url = "github:clemenscodes/hyprhook";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    impermanence = {
      url = "github:nix-community/impermanence";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nixvirt = {
      url = "github:clemenscodes/NixVirt";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    catppuccin = {
      url = "github:catppuccin/nix/86996e2c4ee6a091fddb10de56dd21a1a5972bcb";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
        home-manager = {
          follows = "home-manager";
        };
      };
    };
    anyrun = {
      url = "github:anyrun-org/anyrun";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    cymenixvim = {
      url = "github:clemenscodes/cymenixvim";
    };
    xremap-flake = {
      url = "github:xremap/nix-flake/8001f37b1ffe86e76b62f36afadee2f4acf90e70";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    pwndbg = {
      url = "github:pwndbg/pwndbg";
    };
    umu = {
      url = "github:Open-Wine-Components/umu-launcher?dir=packaging/nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    lutris-overlay = {
      url = "github:clemenscodes/lutris-overlay";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    yubikey-guide = {
      url = "github:drduh/YubiKey-Guide";
      flake = false;
    };
    obs-vkcapture = {
      url = "github:clemenscodes/obs-vkcapture";
      flake = false;
    };
    w3c = {
      url = "github:clemenscodes/W3ChampionsOnLinux";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    peon-ping = {
      url = "github:clemenscodes/peon-ping";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    evglow = {
      url = "github:clemenscodes/evglow";
    };
    claude = {
      url = "github:sadjow/claude-code-nix";
    };
    codex = {
      url = "github:sadjow/codex-cli-nix";
    };
    zed = {
      url = "github:zed-industries/zed/v0.225.13";
    };
    voxtype = {
      url = "github:peteonrails/voxtype";
    };
    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    hyprland.url = "github:hyprwm/Hyprland";
    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins";
      inputs.hyprland.follows = "hyprland";
    };
  };
  outputs = {
    self,
    nixpkgs,
    ...
  } @ inputs: let
    inherit (pkgs) lib;
    system = "x86_64-linux";
    overlays = import ./overlays {
      inherit
        inputs
        pkgs
        lib
        system
        ;
    };
    pkgs = import nixpkgs {
      inherit system;
      overlays =
        overlays
        ++ [
          inputs.nix-cachyos-kernel.overlays.default
          inputs.nix-vscode-extensions.overlays.default
        ];
      config = {
        allowUnfreePredicate = pkg:
          builtins.elem (lib.getName pkg) [
            "nvidia-x11"
            "nvidia-settings"
            "nvidia-persistenced"
            "vscode"
            "vscode-extension-fill-labs-dependi"
            "vscode-extension-ms-vscode-remote-remote-wsl"
            "vscode-extension-ms-vscode-remote-remote-ssh-edit"
            "vscode-extension-ms-vscode-remote-remote-ssh"
            "vscode-extension-ms-vscode-remote-explorer"
            "vscode-extension-anthropic-claude-code"
            "claude-code"
          ];
        permittedInsecurePackages = [
          "nodejs-20.20.2"
          "nodejs-slim-20.20.2"
          # bitwarden-desktop still depends on electron_39 (EOL). Drop once
          # nixpkgs bumps bitwarden-desktop to a supported electron.
          "electron-39.8.10"
        ];
      };
    };
  in {
    formatter = {
      ${system} = pkgs.alejandra;
    };

    packages = {
      ${system} =
        {
          inherit (pkgs) tongo vscode-powerpc-syntax;
        }
        // import ./nix/flake/packages {
          inherit (pkgs) callPackage;
        };
    };

    devShells = {
      ${system} = {
        default = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            cymenixos-scripts
            nil
            alejandra
          ];
        };
      };
    };

    checks = {
      ${system} = import ./nix/flake/checks {
        inherit (pkgs) callPackage lib;
        packages = pkgs;
      };
    };

    nixosModules = {
      ${system} = {
        default = import ./modules {
          inherit inputs pkgs lib;
          cymenixos = self;
        };
      };
    };
  };
}
```

Replace the whole content of `nix/flake/checks/default.nix` with:

```nix
{
  callPackage,
  lib,
  packages,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["adapter" "application" "core" "crates" "docs" "nix" "platform"]);
  };
  core = import ../../../core;
  inherit (core) module_system;
  platform = import ../../../platform/linux {inherit core packages;};
  platform_cases = import ../../../platform/linux/tests {inherit core platform;};
  plan = callPackage ../packages/plan {};
  module_system_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
  core_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit core;}) [
    "core/authority"
    "core/authentication"
    "core/permission"
    "core/composition"
    "application/machine_assembly"
    "application/environment_assembly"
    "core/generation"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  clippy = callPackage ./clippy {inherit plan;};
  evaluation = callPackage ./evaluation {cases = module_system_cases ++ core_cases ++ platform_cases;};
  rust = plan;
  rustfmt = callPackage ./rustfmt {inherit source;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add adapter platform nix flake.nix && nix flake check --print-build-logs`
Expected: exit code 1, with `error: Path 'platform/linux/default.nix' does not exist in Git repository "...".`.

- [ ] **Step 3: Write the implementation**

Create `platform/linux/README.md`:

```markdown
# Linux

The platform Linux: a composition of the adapters below `adapter`, every adapter reached as
`adapters.<port>.<tool>`, and of the domain composed from the packages of concepts. `machine`
assembles the configuration of a machine with the generation of Linux and yields its errors, or
the interfaces of its generation and of its bootloader. `disk_image` writes the image of a disk
that boots a generation.
```

Create `platform/linux/default.nix`:

```nix
{
  core,
  packages,
}: let
  plan_program = packages.callPackage ../../nix/flake/packages/plan {};
  plan_file = import ./plan_file {inherit packages plan_program;};
  adapter_arguments = {inherit core packages plan_file;};
  adapter_directory = ../../adapter;
  adapters = builtins.mapAttrs (port_name: _:
    builtins.mapAttrs (tool_name: _: import (adapter_directory + "/${port_name}/${tool_name}") adapter_arguments)
    (builtins.readDir (adapter_directory + "/${port_name}")))
  (builtins.readDir adapter_directory);
  domain = core.composition {
    machine_extensions = [
      core.startup.extension
      core.services.extension
      core.storage.extension
      core.identity.extension
      core.hardware.extension
      core.generation.extension
    ];
  };
  machine_assembly = import ../../application/machine_assembly {inherit core;};
  port_interface = outcome: port_name: let
    entries = builtins.filter (entry: entry.port_name == port_name) outcome.machine.manifest;
  in
    if entries == []
    then null
    else outcome.machine.interfaces.${(builtins.head entries).digest};
in {
  inherit adapters domain plan_program;
  machine = configuration: let
    outcome = machine_assembly {
      inherit domain;
      configuration = configuration // {generation = adapters.generation.linux {};};
    };
  in
    if outcome.errors != []
    then {inherit (outcome) errors;}
    else {
      inherit (outcome) errors;
      inherit outcome;
      generation = port_interface outcome core.generation.ports.generation.name;
      bootloader = port_interface outcome core.startup.ports.bootloader.name;
    };
  disk_image = packages.callPackage ./disk_image {};
}
```

Create `platform/linux/plan_file/README.md`:

```markdown
# Plan file

Writes a plan of the concept `process` as an executable file: its first line names
`cymenixos-plan` as its interpreter, and the rest is the plan as JSON, every absent value left
out. Such a file is a program of its own, so the kernel, a service manager or another plan starts
it directly.
```

Create `platform/linux/plan_file/default.nix`:

```nix
{
  packages,
  plan_program,
}: let
  inherit (packages) lib;
  present_attributes = lib.filterAttrs (_: value: value != null);
  invocation_document = invocation:
    present_attributes (invocation
      // {
        arguments = map present_attributes (invocation.arguments or []);
      });
  plan_document = plan:
    present_attributes {
      steps = map (step:
        present_attributes (step
          // {
            invocation = invocation_document step.invocation;
          }))
      (plan.steps or []);
      handoff =
        if (plan.handoff or null) == null
        then null
        else invocation_document plan.handoff;
      rescue =
        if (plan.rescue or null) == null
        then null
        else invocation_document plan.rescue;
    };
in {
  program = plan_program;
  executable = name: plan:
    packages.writeTextFile {
      inherit name;
      executable = true;
      text = "#!${plan_program}/bin/cymenixos-plan\n" + builtins.toJSON (plan_document plan);
    };
}
```

Create `platform/linux/disk_image/README.md`:

```markdown
# Disk image

An image of a disk with a file system ext4 of its label and size, which contains the closure of a
generation in `/nix/store`, its kernel and its initramfs below `/boot`, the menu of its bootloader
with the entry of the generation, and the mount points of the system.
```

Create `platform/linux/disk_image/default.nix`:

```nix
{
  closureInfo,
  e2fsprogs,
  lib,
  stdenvNoCC,
}: {
  generation,
  bootloader,
  label,
  size,
}: let
  boot_directory = "/boot/${baseNameOf generation.path}";
  entry = lib.replaceStrings ["@title@" "@kernel@" "@initramfs@" "@parameters@"] ["cymenixos" "${boot_directory}/kernel" "${boot_directory}/initramfs" (builtins.concatStringsSep " " generation.parameters)] bootloader.entry_template;
  menu = bootloader.menu_header + entry;
  closure = closureInfo {rootPaths = [generation.path];};
in
  stdenvNoCC.mkDerivation {
    name = "disk.raw";
    dontUnpack = true;
    nativeBuildInputs = [e2fsprogs];
    inherit menu;
    passAsFile = ["menu"];
    buildPhase = ''
      root="$PWD/root"
      mkdir -p "$root/nix/store" "$root${boot_directory}" "$root$(dirname ${bootloader.menu_path})" "$root/proc" "$root/sys" "$root/dev" "$root/run" "$root/tmp" "$root/etc"
      while read -r store_path; do
        cp -a "$store_path" "$root/nix/store/"
      done < ${closure}/store-paths
      cp ${generation.kernel} "$root${boot_directory}/kernel"
      cp ${generation.initramfs} "$root${boot_directory}/initramfs"
      cp "$menuPath" "$root${bootloader.menu_path}"
      mke2fs -q -t ext4 -d "$root" -L ${label} disk.raw ${size}
    '';
    installPhase = ''
      cp disk.raw "$out"
    '';
  }
```

Create `adapter/bootloader/grub_libreboot/README.md`:

```markdown
# GRUB of Libreboot

The adapter `grub_libreboot` of the port `startup.bootloader`. GRUB already lives in the flash of
the machine as the payload of Libreboot and reads `/boot/grub/grub.cfg`, so the adapter installs
no code and writes the menu alone. Every entry retains the graphics mode of the payload.
```

Create `adapter/bootloader/grub_libreboot/default.nix`:

```nix
{core, ...}: let
  inherit (core.module_system) adapter;
in
  adapter {
    port = core.startup.ports.bootloader;
    name = "grub_libreboot";
    implementation = {settings, ...}: {
      interface = {
        menu_path = "/boot/grub/grub.cfg";
        menu_header = "set timeout=${toString settings.menu_timeout}\n";
        entry_template = ''
          menuentry "@title@" {
            set gfxpayload=keep
            linux @kernel@ @parameters@
            initrd @initramfs@
          }
        '';
      };
    };
  }
```

Create `adapter/device_manager/eudev/README.md`:

```markdown
# Eudev

The adapter `eudev` of the port `services.device_manager`. While the system starts, it starts the
daemon of eudev, triggers an event for every device, and waits until every event is settled.
```

Create `adapter/device_manager/eudev/default.nix`:

```nix
{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
in
  adapter {
    port = core.services.ports.device_manager;
    name = "eudev";
    receivers = [core.services.ports.service_manager];
    implementation = _: {
      contributions = [
        (contribution core.services.ports.service_manager {
          start_steps = [
            (process.step "device_daemon" (process.invocation "${packages.eudev}/bin/udevd" ["--daemon"]) {})
            (process.step "device_trigger" (process.invocation "${packages.eudev}/bin/udevadm" ["trigger" "--action=add"]) {predecessors = ["device_daemon"];})
            (process.step "device_settlement" (process.invocation "${packages.eudev}/bin/udevadm" ["settle"]) {predecessors = ["device_trigger"];})
          ];
        })
      ];
    };
  }
```

Create `adapter/file_system/ext4/README.md`:

```markdown
# Ext4

The adapter `ext4` of the port `storage.file_system`. The root is mounted by its label in the
initramfs, once the module `ext4` is loaded, and retried while its device is not yet there; every
other mount point is mounted by the activation.
```

Create `adapter/file_system/ext4/default.nix`:

```nix
{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
in
  adapter {
    port = core.storage.ports.file_system;
    name = "ext4";
    receivers = [core.startup.ports.initramfs core.generation.ports.generation];
    implementation = {settings, ...}: let
      device = "LABEL=${settings.label}";
      retry = {
        interval_milliseconds = 250;
        time_bound_milliseconds = 15000;
      };
    in {
      contributions =
        if settings.mount_point == "/"
        then [
          (contribution core.startup.ports.initramfs {
            modules = ["ext4"];
            steps = [
              (process.step "root" (process.invocation "${packages.util-linux}/bin/mount" ["-t" "ext4" device "/sysroot"]) {
                predecessors = ["devices" "processes" "modules"];
                inherit retry;
              })
            ];
          })
        ]
        else [
          (contribution core.generation.ports.generation {
            steps = [
              (process.step "mount ${settings.mount_point}" (process.invocation "${packages.util-linux}/bin/mount" ["--mkdir" "-t" "ext4" device settings.mount_point]) {
                predecessors = ["runtime"];
                inherit retry;
              })
            ];
          })
        ];
    };
  }
```

Create `adapter/generation/linux/README.md`:

```markdown
# Linux

The adapter `linux` of the port `generation`. Its activation is a plan: it mounts `/run`, links
every configuration file to its source, follows every contributed step after the steps `runtime`
and `configuration` it names, and hands off to the first process of the service manager. The
generation is a directory with the activation, the image of the kernel and the image of the
initramfs, and its boot entry states the parameters of the kernel.
```

Create `adapter/generation/linux/default.nix`:

```nix
{
  core,
  packages,
  plan_file,
}: let
  inherit (core.module_system) adapter;
  inherit (core) process;
in
  adapter {
    port = core.generation.ports.generation;
    name = "linux";
    implementation = {
      dependencies,
      contributions,
      ...
    }: let
      configuration_files = builtins.concatMap (contribution: contribution.configuration_files or []) contributions;
      contributed_steps = builtins.concatMap (contribution: contribution.steps or []) contributions;
      file_steps =
        builtins.concatMap (configuration_file: [
          (process.step "directory ${configuration_file.path}" (process.invocation "${packages.coreutils}/bin/mkdir" ["-p" (dirOf configuration_file.path)]) {predecessors = ["runtime"];})
          (process.step "file ${configuration_file.path}" (process.invocation "${packages.coreutils}/bin/ln" ["-sfn" configuration_file.source configuration_file.path]) {predecessors = ["directory ${configuration_file.path}"];})
        ])
        configuration_files;
      base_steps = [
        (process.step "runtime" (process.invocation "${packages.util-linux}/bin/mount" ["-t" "tmpfs" "tmpfs" "/run"]) {})
        (process.step "configuration" (process.invocation "${packages.coreutils}/bin/true" []) {predecessors = map (file_step: file_step.name) file_steps;})
      ];
      activation = plan_file.executable "activation" {
        steps = base_steps ++ file_steps ++ contributed_steps;
        handoff = process.invocation dependencies.service_manager.init_program [];
        rescue = process.invocation "${packages.busybox}/bin/busybox" ["sh"];
      };
      generation = packages.linkFarm "generation" [
        {
          name = "activation";
          path = activation;
        }
        {
          name = "kernel";
          path = dependencies.kernel.image;
        }
        {
          name = "initramfs";
          path = dependencies.initramfs.image;
        }
      ];
    in {
      interface = {
        path = "${generation}";
        parameters = dependencies.kernel.parameters ++ ["init=${generation}/activation"];
        kernel = dependencies.kernel.image;
        initramfs = dependencies.initramfs.image;
      };
    };
  }
```

Create `adapter/hardware_model/qemu/README.md`:

```markdown
# QEMU

The adapter `qemu` of the port `hardware.model`: a virtual machine with its disks on virtio and
its console on the first serial port.
```

Create `adapter/hardware_model/qemu/default.nix`:

```nix
{core, ...}: let
  inherit (core.module_system) adapter contribution;
in
  adapter {
    port = core.hardware.ports.model;
    name = "qemu";
    receivers = [core.startup.ports.initramfs core.startup.ports.kernel];
    implementation = _: {
      contributions = [
        (contribution core.startup.ports.initramfs {modules = ["virtio_pci" "virtio_blk"];})
        (contribution core.startup.ports.kernel {parameters = ["console=ttyS0,115200"];})
      ];
    };
  }
```

Create `adapter/identity/linux/README.md`:

```markdown
# Linux

The adapter `linux` of the port `identity`: the host name of the kernel and `/etc/hostname`.
```

Create `adapter/identity/linux/default.nix`:

```nix
{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
in
  adapter {
    port = core.identity.ports.identity;
    name = "linux";
    receivers = [core.generation.ports.generation];
    implementation = {settings, ...}: {
      contributions = [
        (contribution core.generation.ports.generation {
          configuration_files = [
            {
              path = "/etc/hostname";
              source = "${packages.writeText "hostname" "${settings.host_name}\n"}";
            }
          ];
          steps = [
            (process.step "host_name" (process.invocation "${packages.busybox}/bin/hostname" [settings.host_name]) {})
          ];
        })
      ];
    };
  }
```

Create `adapter/initramfs/cpio/README.md`:

```markdown
# Cpio

The adapter `cpio` of the port `startup.initramfs`: an archive of cpio, compressed with zstd, whose
`/init` is a plan the executor follows. Its own steps create the mount points, mount `devtmpfs`,
`proc` and `sysfs`, load every module a contributor names from the closure of the modules of the
kernel, and end in the step `modules`. A contributed step follows the steps `devices`,
`processes`, `system` and `modules` it needs. Once every step has succeeded, `switch_root` moves to
`/sysroot` and starts the program the kernel parameter `init` names; when a step fails, a shell
opens on the console.
```

Create `adapter/initramfs/cpio/default.nix`:

```nix
{
  core,
  packages,
  plan_file,
}: let
  inherit (core.module_system) adapter;
  inherit (core) process;
  step = name: program: arguments: predecessors: process.step name (process.invocation program arguments) {inherit predecessors;};
in
  adapter {
    port = core.startup.ports.initramfs;
    name = "cpio";
    implementation = {
      dependencies,
      contributions,
      ...
    }: let
      module_names = builtins.concatMap (contribution: contribution.modules or []) contributions;
      contributed_steps = builtins.concatMap (contribution: contribution.steps or []) contributions;
      modules_closure = packages.makeModulesClosure {
        kernel = dependencies.kernel.modules;
        rootModules = module_names;
        firmware = packages.emptyDirectory;
        allowMissing = true;
      };
      module_steps = map (module_name: step "module ${module_name}" "${packages.kmod}/bin/modprobe" ["-d" "${modules_closure}" module_name] ["system"]) module_names;
      base_steps = [
        (step "mount_points" "${packages.coreutils}/bin/mkdir" ["-p" "/dev" "/proc" "/sys" "/sysroot"] [])
        (step "devices" "${packages.util-linux}/bin/mount" ["-t" "devtmpfs" "devtmpfs" "/dev"] ["mount_points"])
        (step "processes" "${packages.util-linux}/bin/mount" ["-t" "proc" "proc" "/proc"] ["mount_points"])
        (step "system" "${packages.util-linux}/bin/mount" ["-t" "sysfs" "sysfs" "/sys"] ["mount_points"])
        (step "modules" "${packages.coreutils}/bin/true" [] (["system"] ++ map (module_step: module_step.name) module_steps))
      ];
      plan = {
        steps = base_steps ++ module_steps ++ contributed_steps;
        handoff = {
          program = "${packages.util-linux}/bin/switch_root";
          arguments = [
            (process.text_argument "/sysroot")
            (process.kernel_parameter_argument "init")
          ];
        };
        rescue = process.invocation "${packages.busybox}/bin/busybox" ["sh"];
      };
      initrd = packages.makeInitrdNG {
        compressor = "zstd";
        contents =
          [
            {
              source = plan_file.executable "init" plan;
              target = "/init";
            }
            {source = plan_file.program;}
            {source = packages.coreutils;}
            {source = packages.util-linux;}
            {source = packages.kmod;}
            {source = packages.busybox;}
            {source = modules_closure;}
          ]
          ++ map (contributed_step: {source = contributed_step.invocation.program;}) contributed_steps;
      };
    in {
      interface.image = "${initrd}/initrd";
    };
  }
```

Create `adapter/kernel/linux/README.md`:

```markdown
# Linux

The adapter `linux` of the port `startup.kernel`: the kernel of its `package`, `linux` of nixpkgs
by default, with its image, the output of its modules, its version, and the parameters every
contributor states.
```

Create `adapter/kernel/linux/default.nix`:

```nix
{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter structure type;
in
  adapter {
    port = core.startup.ports.kernel;
    name = "linux";
    settings = structure.closed "linux" {
      package = structure.field type.derivation {default = packages.linux;};
    };
    implementation = {
      settings,
      contributions,
      ...
    }: {
      interface = {
        image = "${settings.package}/bzImage";
        inherit (settings.package) modules version;
        parameters = builtins.concatMap (contribution: contribution.parameters or []) contributions;
      };
    };
  }
```

Create `adapter/service_manager/runit/README.md`:

```markdown
# Runit

The adapter `runit` of the port `services.service_manager`. Its stages are plans: stage 1 follows
every start step, stage 2 hands off to `runsvdir` over `/etc/service`, and stage 3 ends. Every
service is a directory whose `run` is a plan that hands off to the invocation of the service, and
whose `supervise` is a link into `/run/runit`, so the store stays read only. It contributes the
links `/etc/runit` and `/etc/service` to the generation, and a step for the directory of every
supervision, and its first process is `runit`.
```

Create `adapter/service_manager/runit/default.nix`:

```nix
{
  core,
  packages,
  plan_file,
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  supervision_path = service_name: "/run/runit/supervise.${service_name}";
in
  adapter {
    port = core.services.ports.service_manager;
    name = "runit";
    receivers = [core.generation.ports.generation];
    implementation = {contributions, ...}: let
      services = builtins.concatMap (contribution: contribution.services or []) contributions;
      start_steps = builtins.concatMap (contribution: contribution.start_steps or []) contributions;
      service_directory = service:
        packages.linkFarm "service-${service.name}" [
          {
            name = "run";
            path = plan_file.executable "run" {handoff = service.invocation;};
          }
          {
            name = "supervise";
            path = supervision_path service.name;
          }
        ];
      service_directories = packages.linkFarm "services" (map (service: {
          inherit (service) name;
          path = service_directory service;
        })
        services);
      stages = packages.linkFarm "runit-stages" [
        {
          name = "1";
          path = plan_file.executable "1" {steps = start_steps;};
        }
        {
          name = "2";
          path = plan_file.executable "2" {
            handoff = (process.invocation "${packages.runit}/bin/runsvdir" ["-P" "/etc/service"]) // {environment.PATH = "${packages.runit}/bin";};
          };
        }
        {
          name = "3";
          path = plan_file.executable "3" {};
        }
      ];
    in {
      interface.init_program = "${packages.runit}/bin/runit";
      contributions = [
        (contribution core.generation.ports.generation {
          configuration_files = [
            {
              path = "/etc/runit";
              source = "${stages}";
            }
            {
              path = "/etc/service";
              source = "${service_directories}";
            }
          ];
          steps = map (service: process.step "supervision ${service.name}" (process.invocation "${packages.coreutils}/bin/mkdir" ["-p" (supervision_path service.name)]) {predecessors = ["runtime"];}) services;
        })
      ];
    };
  }
```

Create `adapter/terminal_login/agetty/README.md`:

```markdown
# Agetty

The adapter `agetty` of the port `services.terminal_login`: a service of `agetty` of util-linux for
every terminal, of the type `vt100` for a serial terminal and `linux` for every other.
```

Create `adapter/terminal_login/agetty/default.nix`:

```nix
{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  terminal_type = terminal:
    if builtins.substring 0 4 terminal == "ttyS"
    then "vt100"
    else "linux";
in
  adapter {
    port = core.services.ports.terminal_login;
    name = "agetty";
    receivers = [core.services.ports.service_manager];
    implementation = {settings, ...}: {
      contributions = [
        (contribution core.services.ports.service_manager {
          services =
            map (terminal: {
              name = "getty-${terminal}";
              invocation = process.invocation "${packages.util-linux}/bin/agetty" ["--noclear" "--retain-baud" terminal "115200,38400,9600" (terminal_type terminal)];
            })
            settings.terminals;
        })
      ];
    };
  }
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet adapter platform nix flake.nix && alejandra --check adapter platform nix flake.nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add adapter platform nix flake.nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 82 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add adapter platform nix flake.nix
git commit --message "feat(platform): the adapters of Linux and the platform that composes them"
```

### Task 4: The gate boot

**Files:**
- Create: `nix/flake/checks/boot/{default.nix,README.md}`
- Modify: `nix/flake/checks/default.nix` (replace it whole)

**Interfaces:**
- Consumes: the platform Linux.
- Produces: `checks.x86_64-linux.boot`, which assembles a machine of QEMU with `grub_libreboot`, `linux`, `cpio`, `runit`, `agetty` on `ttyS0`, `eudev`, a root `ext4` labelled `root` and the host name `cymenixos`, writes its disk image, imitates the GRUB payload of Libreboot with an image of `grub-mkrescue` whose menu loads `/boot/grub/grub.cfg` of the disk, boots it with KVM, and passes once the serial console shows `cymenixos login:` within 120 seconds.

- [ ] **Step 1: Write the cases first**

Replace the whole content of `nix/flake/checks/default.nix` with:

```nix
{
  callPackage,
  lib,
  packages,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["adapter" "application" "core" "crates" "docs" "nix" "platform"]);
  };
  core = import ../../../core;
  inherit (core) module_system;
  platform = import ../../../platform/linux {inherit core packages;};
  platform_cases = import ../../../platform/linux/tests {inherit core platform;};
  plan = callPackage ../packages/plan {};
  module_system_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
  core_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit core;}) [
    "core/authority"
    "core/authentication"
    "core/permission"
    "core/composition"
    "application/machine_assembly"
    "application/environment_assembly"
    "core/generation"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  boot = callPackage ./boot {inherit core platform;};
  clippy = callPackage ./clippy {inherit plan;};
  evaluation = callPackage ./evaluation {cases = module_system_cases ++ core_cases ++ platform_cases;};
  rust = plan;
  rustfmt = callPackage ./rustfmt {inherit source;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add nix && nix flake check --print-build-logs`
Expected: exit code 1, with `error: Path 'nix/flake/checks/boot' does not exist in Git repository "...".`.

- [ ] **Step 3: Write the implementation**

Create `nix/flake/checks/boot/README.md`:

```markdown
# Boot

Boots a machine of the platform Linux in QEMU: GRUB as the payload of Libreboot, which loads the
menu the adapter `grub_libreboot` wrote, the kernel `linux`, the initramfs `cpio`, `runit`,
`eudev` and `agetty` on the serial console, the root `ext4`. It fails unless the serial console
shows `cymenixos login:` within 120 seconds.
```

Create `nix/flake/checks/boot/default.nix`:

```nix
{
  core,
  grub2,
  mtools,
  platform,
  qemu_kvm,
  stdenvNoCC,
  writeText,
  xorriso,
}: let
  inherit (platform) adapters;
  machine = platform.machine {
    hardware = {
      firmware = "libreboot";
      model = adapters.hardware_model.qemu {};
    };
    startup = {
      bootloader = adapters.bootloader.grub_libreboot {menu_timeout = 1;};
      kernel = adapters.kernel.linux {};
      initramfs = adapters.initramfs.cpio {};
    };
    services = {
      service_manager = adapters.service_manager.runit {};
      terminal_login = adapters.terminal_login.agetty {terminals = ["ttyS0"];};
      device_manager = adapters.device_manager.eudev {};
    };
    storage.root = adapters.file_system.ext4 {
      mount_point = "/";
      label = "root";
    };
    identity = adapters.identity.linux {host_name = "cymenixos";};
  };
  disk = platform.disk_image {
    inherit (machine) generation bootloader;
    label = "root";
    size = "2G";
  };
  payload_menu = writeText "payload.cfg" ''
    serial --unit=0 --speed=115200
    terminal_input serial
    terminal_output serial
    set root=(hd0)
    configfile /boot/grub/grub.cfg
  '';
  payload = stdenvNoCC.mkDerivation {
    name = "payload.iso";
    dontUnpack = true;
    nativeBuildInputs = [grub2 mtools xorriso];
    buildPhase = ''
      mkdir -p iso/boot/grub
      cp ${payload_menu} iso/boot/grub/grub.cfg
      grub-mkrescue --output payload.iso iso
    '';
    installPhase = ''
      cp payload.iso "$out"
    '';
  };
in
  if machine.errors != []
  then throw (builtins.concatStringsSep "\n" (map core.error.description machine.errors))
  else
    stdenvNoCC.mkDerivation {
      name = "boot";
      dontUnpack = true;
      nativeBuildInputs = [qemu_kvm];
      requiredSystemFeatures = ["kvm"];
      buildPhase = ''
        cp ${disk} disk.raw
        chmod u+w disk.raw
        touch serial.log
        qemu-system-x86_64 -machine accel=kvm:tcg -m 1024 -display none -no-reboot -serial file:serial.log -drive file=disk.raw,if=virtio,format=raw -cdrom ${payload} -boot d &
        qemu=$!
        login_presence=absence
        for second in $(seq 120); do
          if grep --quiet "cymenixos login:" serial.log; then
            login_presence=presence
            break
          fi
          sleep 1
        done
        if kill "$qemu"; then
          wait "$qemu" || echo "[BOOT] QEMU ended on its signal."
        fi
        if [ "$login_presence" = absence ]; then
          tail --lines 60 serial.log
          echo "[BOOT] the machine reached no login prompt within 120 seconds."
          exit 1
        fi
        echo "[BOOT] the machine reached the login prompt."
      '';
      installPhase = ''
        touch "$out"
      '';
    }
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet nix && alejandra --check nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 82 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add nix
git commit --message "feat(checks): boot a machine of the platform Linux in QEMU to its login prompt"
```

### Task 5: The gates as built

**Files:**
- Modify: `docs/GATES.md`

**Interfaces:**
- Consumes: the code of the earlier tasks.
- Produces: a document whose examples are the forms the code accepts.

- [ ] **Step 1: Replace a passage**

In `docs/GATES.md`, replace this text:

```markdown
Every gate reads `application`, `core`, `docs` and `nix`, and the
old tree is exempt until it goes.
```

with this text:

```markdown
Every gate reads `adapter`, `application`, `core`, `crates`, `docs`,
`nix` and `platform`, and the old tree is exempt until it goes.
```

- [ ] **Step 2: Replace a passage**

In `docs/GATES.md`, replace this text:

```markdown
| `comment` | a comment in a Nix file or a shell script |
```

with this text:

```markdown
| `boot` | a machine of the platform Linux that shows no login prompt on its serial console in QEMU within 120 seconds |
| `clippy` | a lint of clippy in a crate, with every lint of `all` and `pedantic` denied |
| `comment` | a comment in a Nix file, a shell script or a file of Rust |
```

- [ ] **Step 3: Replace a passage**

In `docs/GATES.md`, replace this text:

```markdown
| `readme` | a directory with a `default.nix` and no `README.md` |
```

with this text:

```markdown
| `readme` | a directory with a `default.nix` or a `Cargo.toml` and no `README.md` |
| `rust` | a test of a crate that fails, run by nextest while the executor of plans builds |
| `rustfmt` | a file of Rust that rustfmt would change |
```

- [ ] **Step 4: Run the gate**

Run: `git add docs/GATES.md && nix flake check --print-build-logs`
Expected: exit code 0; the gate `word` reads the changed document too.

- [ ] **Step 5: Commit**

```bash
git add docs/GATES.md
git commit --message "docs: list the gates boot, clippy, rust and rustfmt"
```

### Task 6: The open question of M3

**Files:**
- Modify: `docs/ROADMAP.md`

**Interfaces:**
- Consumes: the code of the earlier tasks.
- Produces: a document whose examples are the forms the code accepts.

- [ ] **Step 1: Replace a passage**

In `docs/ROADMAP.md`, replace this text:

```markdown
## Open

No question is open.
```

with this text:

```markdown
## Open

- Q1. M3 is built with the adapter `grub_libreboot` instead of `grub_bios`, because nani, one of
  the first machines to move, boots from the GRUB payload of Libreboot, and the gate `boot`
  imitates that payload in QEMU. The accounts of M3 join M4 with the account database, since a
  login prompt needs no account. The names of the crates of the family `plan` and of the packages
  of concepts are proposed in `docs/plans/BOOT.md`. Recommendation: retain both changes and the
  names, and let `grub_bios` follow with the first machine that boots from a BIOS.
```

- [ ] **Step 2: Run the gate**

Run: `git add docs/ROADMAP.md && nix flake check --print-build-logs`
Expected: exit code 0; the gate `word` reads the changed document too.

- [ ] **Step 3: Commit**

```bash
git add docs/ROADMAP.md
git commit --message "docs: ask the owner about the bootloader, the accounts and the names of M3"
```

## After this plan

M4 follows in a plan of its own: the transitions of a running machine with the command line `cymenixos`, a switch, a rollback, the costs of every change, `/etc` without drift, and the accounts with their database.
