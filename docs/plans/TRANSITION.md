# The transitions of a machine: plan for M4

> **For agentic workers:** REQUIRED SUB-SKILL: Use subagent-driven-development (recommended) or executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A running machine switches to a new generation and rolls back without a reboot, through the program `cymenixos`: it compares the manifests and refuses a change that costs more than an activation, writes the boot menu with every generation of the profile, links the configuration of the generation without silent drift, realizes the accounts with identifiers that never change, and follows the plan `switch` of the generation, while `runit` follows the managed links of its services.

**Architecture:** `cymenixos` is the family `transition` in Rust after the layers of `docs/ARCHITECTURE.md`: four concepts of the domain, one application with its use cases and driven ports, six adapters and the program. The generation of the platform Linux writes the records the program reads, the platform states the manifest and the accounts as settings of the generation, and the gate `transition` proves a switch and a rollback in QEMU.

**Tech Stack:** Nix 2.34; Rust 1.99 with the edition 2024, serde, serde_json and clap; the packages of M3 and QEMU with KVM.

## Global Constraints

- `CLAUDE.md`, `docs/STYLE.md` and `docs/GATES.md` bind every task, the section "Rust" of `docs/STYLE.md` every crate. No step reads a file of Sous or assumes a path of it.
- Every identifier contains a noun and is written in snake case, none is shortened, none contains a word `docs/STYLE.md` refuses in names, and no name shadows another.
- No file of the new tree contains a word of `nix/flake/checks/word/refused_forms.txt`, and no text contains an em dash.
- The code below `core` and `application` reaches `builtins` alone. Nothing in the new tree knows systemd, and every step on the machine is a plan of the executor.
- No Nix file, script or file of Rust contains a comment, and every directory with a `default.nix` or a `Cargo.toml` has a `README.md` beside it.
- A flake sees tracked files alone: `git add` every new file before a gate runs.
- The gate is every check whose derivation the change alters, built side by side, and `evaluation`, as `docs/GATES.md` states, and only exit code 0 counts. The gates `boot` and `transition` need the system feature `kvm`.
- A commit message has the form `type(scope): text` and names no assistant as its author or coauthor. A commit is signed; where gpg cannot sign, the work stops and the owner is told. Nothing is pushed.

---

### Task 1: The program cymenixos in Rust

**Files:**
- Create: every crate below `crates/transition`, `nix/flake/packages/transition/{default.nix,README.md}`
- Modify: `Cargo.toml`, `Cargo.lock`, `nix/flake/packages/{default.nix,README.md}` (replace each whole)

**Interfaces:**
- Consumes: the workspace and the gates of M3.
- Produces:
  - The family `transition`: `transition_core_link` (links, presences, operations and the synchronization that refuses a manual change and a foreign entry), `transition_core_account` (accounts, sources of identifiers and passwords, and the allocation that retains every identifier and gives a new account the lowest free one from 1000 on), `transition_core_menu` (boot entries and the menu from a template), `transition_core_generation` (costs, manifest entries and the cost of the change from one manifest to the next), `transition_application` (the use cases `try_activate`, `try_boot`, `try_switch` and `try_roll_back` of `transition::Transition`, and the driven ports `file_system`, `record_reader`, `state_store`, `account_database`, `profile_store` and `plan_runner`), six adapters, and the program `cymenixos` with the requests `activate <entry>`, `boot <generation>`, `switch <generation>` and `roll-back`.
  - The records of a generation that `cymenixos` reads: `configuration.json` `[{ path; target; }]`, `accounts.json` `[{ name; home; shell; identifier ?; password_file ?; }]`, `boot.json` `{ kernel; initramfs; parameters; menu_path; menu_header; entry_template; boot_directory; boot_mount_point; }` and `manifest.json`, the manifest of the assembly; and its plan `switch`.
  - The state it retains: `/var/lib/cymenixos/configuration.json`, `/var/lib/cymenixos/allocation.json`, `/run/cymenixos/generation` and the profile `/nix/var/nix/profiles/cymenixos`.
  - `packages.x86_64-linux.transition`, the program `cymenixos`.

- [ ] **Step 1: Write the cases first**

Replace the whole content of `Cargo.toml` with:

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
  "crates/transition/infrastructure/account_database/etc_files",
  "crates/transition/infrastructure/file_system/standard",
  "crates/transition/infrastructure/plan_runner/child_process",
  "crates/transition/infrastructure/profile_store/nix_profile",
  "crates/transition/infrastructure/record_reader/json_file",
  "crates/transition/infrastructure/state_store/file_system",
  "crates/transition/application",
  "crates/transition/core/account",
  "crates/transition/core/generation",
  "crates/transition/core/link",
  "crates/transition/core/menu",
  "crates/transition/presentation/command_line",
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
transition_infrastructure_account_database_etc_files = { path = "crates/transition/infrastructure/account_database/etc_files" }
transition_infrastructure_file_system_standard = { path = "crates/transition/infrastructure/file_system/standard" }
transition_infrastructure_plan_runner_child_process = { path = "crates/transition/infrastructure/plan_runner/child_process" }
transition_infrastructure_profile_store_nix_profile = { path = "crates/transition/infrastructure/profile_store/nix_profile" }
transition_infrastructure_record_reader_json_file = { path = "crates/transition/infrastructure/record_reader/json_file" }
transition_infrastructure_state_store_file_system = { path = "crates/transition/infrastructure/state_store/file_system" }
transition_application = { path = "crates/transition/application" }
transition_core_account = { path = "crates/transition/core/account" }
transition_core_generation = { path = "crates/transition/core/generation" }
transition_core_link = { path = "crates/transition/core/link" }
transition_core_menu = { path = "crates/transition/core/menu" }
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

Replace the whole content of `Cargo.lock` with:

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
name = "transition_infrastructure_account_database_etc_files"
version = "0.1.0"
dependencies = [
 "transition_application",
]

[[package]]
name = "transition_infrastructure_file_system_standard"
version = "0.1.0"
dependencies = [
 "transition_application",
 "transition_core_link",
]

[[package]]
name = "transition_infrastructure_plan_runner_child_process"
version = "0.1.0"
dependencies = [
 "transition_application",
]

[[package]]
name = "transition_infrastructure_profile_store_nix_profile"
version = "0.1.0"
dependencies = [
 "transition_application",
]

[[package]]
name = "transition_infrastructure_record_reader_json_file"
version = "0.1.0"
dependencies = [
 "serde",
 "serde_json",
 "transition_application",
 "transition_core_account",
 "transition_core_generation",
 "transition_core_link",
]

[[package]]
name = "transition_infrastructure_state_store_file_system"
version = "0.1.0"
dependencies = [
 "serde",
 "serde_json",
 "transition_application",
 "transition_core_account",
 "transition_core_link",
]

[[package]]
name = "transition_application"
version = "0.1.0"
dependencies = [
 "transition_core_account",
 "transition_core_generation",
 "transition_core_link",
 "transition_core_menu",
]

[[package]]
name = "transition_core_account"
version = "0.1.0"

[[package]]
name = "transition_core_generation"
version = "0.1.0"

[[package]]
name = "transition_core_link"
version = "0.1.0"

[[package]]
name = "transition_core_menu"
version = "0.1.0"

[[package]]
name = "transition_presentation_command_line"
version = "0.1.0"
dependencies = [
 "clap",
 "transition_infrastructure_account_database_etc_files",
 "transition_infrastructure_file_system_standard",
 "transition_infrastructure_plan_runner_child_process",
 "transition_infrastructure_profile_store_nix_profile",
 "transition_infrastructure_record_reader_json_file",
 "transition_infrastructure_state_store_file_system",
 "transition_application",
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

Replace the whole content of `nix/flake/packages/README.md` with:

```markdown
# Packages

The pure packages of CymenixOS, each built from the crates below `crates` and known to no
module. `plan` is the executor of plans, and `transition` is the program `cymenixos`.
```

Replace the whole content of `nix/flake/packages/default.nix` with:

```nix
{callPackage}: {
  plan = callPackage ./plan {};
  transition = callPackage ./transition {};
}
```

Create `nix/flake/packages/transition/README.md`:

```markdown
# Transition

The program `cymenixos`, which activates, boots, switches and rolls back the generations of a
machine, built from the crates of the family `transition` as a pure package. Its build runs every
test of the workspace through nextest.
```

Create `nix/flake/packages/transition/default.nix`:

```nix
{
  cargo-nextest,
  lib,
  rustPlatform,
}:
rustPlatform.buildRustPackage {
  pname = "cymenixos";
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
  cargoBuildFlags = ["--package" "transition_presentation_command_line"];
  nativeCheckInputs = [cargo-nextest];
  useNextest = true;
  meta.mainProgram = "cymenixos";
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add crates nix Cargo.toml Cargo.lock && nix flake check --print-build-logs`
Expected: exit code 1; the build of the gates `rust` and `clippy` fails, because the workspace names the crates below `crates/transition`, which do not exist yet.

- [ ] **Step 3: Write the implementation**

Create `crates/transition/infrastructure/account_database/etc_files/Cargo.toml`:

```text
[package]
name = "transition_infrastructure_account_database_etc_files"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
transition_application.workspace = true

[lints]
workspace = true
```

Create `crates/transition/infrastructure/account_database/etc_files/README.md`:

```markdown
# transition_infrastructure_account_database_etc_files

The adapter of the port `account_database` that writes `/etc/passwd`, `/etc/group` and
`/etc/shadow`, every account with its own group of its identifier, a locked password where it has
no hash, and creates the home of every account that lacks one, owned by it.
```

Create `crates/transition/infrastructure/account_database/etc_files/src/error/mod.rs`:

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

Create `crates/transition/infrastructure/account_database/etc_files/src/lib.rs`:

```text
mod error;

use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::PermissionsExt;
use std::os::unix::fs::chown;
use std::path::Path;
use std::path::PathBuf;

use transition_application::port::account_database;
use transition_application::realized_account::RealizedAccount;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AccountDatabase {
    directory: PathBuf,
}

impl From<()> for AccountDatabase {
    fn from((): ()) -> Self {
        let directory = PathBuf::from("/etc");
        Self { directory }
    }
}

impl From<PathBuf> for AccountDatabase {
    fn from(directory: PathBuf) -> Self {
        Self { directory }
    }
}

fn path_error(path: &Path, source: &std::io::Error) -> Error {
    Error {
        path: path.display().to_string(),
        description: source.to_string(),
    }
}

impl AccountDatabase {
    fn try_write_file(&self, name: &str, text: &str, mode: u32) -> Result<(), Error> {
        let path = self.directory.join(name);
        let temporary_path = self.directory.join(format!("{name}.cymenixos-accounts"));
        fs::write(&temporary_path, text).map_err(|source| path_error(&temporary_path, &source))?;
        let permissions = fs::Permissions::from_mode(mode);
        fs::set_permissions(&temporary_path, permissions)
            .map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, &path).map_err(|source| path_error(&path, &source))
    }
}

fn try_create_home(account: &RealizedAccount) -> Result<(), Error> {
    let home = Path::new(account.home());
    if let Some(parent) = home.parent() {
        fs::create_dir_all(parent).map_err(|source| path_error(parent, &source))?;
    }
    match fs::create_dir(home) {
        Ok(()) => {}
        Err(source) if source.kind() == ErrorKind::AlreadyExists => return Ok(()),
        Err(source) => return Err(path_error(home, &source)),
    }
    let identifier = account.identifier();
    chown(home, Some(identifier), Some(identifier)).map_err(|source| path_error(home, &source))?;
    let permissions = fs::Permissions::from_mode(0o700);
    fs::set_permissions(home, permissions).map_err(|source| path_error(home, &source))
}

impl account_database::AccountDatabase for AccountDatabase {
    type Error = Error;

    fn try_write_accounts(&self, accounts: &[RealizedAccount]) -> Result<(), Self::Error> {
        let mut passwd_lines = Vec::new();
        let mut group_lines = Vec::new();
        let mut shadow_lines = Vec::new();
        for account in accounts {
            let name = account.name();
            let identifier = account.identifier();
            let home = account.home();
            let shell = account.shell();
            let password = account.maybe_password_hash().unwrap_or("!");
            passwd_lines.push(format!(
                "{name}:x:{identifier}:{identifier}::{home}:{shell}\n"
            ));
            group_lines.push(format!("{name}:x:{identifier}:\n"));
            shadow_lines.push(format!("{name}:{password}:1::::::\n"));
        }
        let passwd = passwd_lines.concat();
        let group = group_lines.concat();
        let shadow = shadow_lines.concat();
        self.try_write_file("passwd", &passwd, 0o644)?;
        self.try_write_file("group", &group, 0o644)?;
        self.try_write_file("shadow", &shadow, 0o600)?;
        for account in accounts {
            try_create_home(account)?;
        }
        Ok(())
    }
}
```

Create `crates/transition/infrastructure/file_system/standard/Cargo.toml`:

```text
[package]
name = "transition_infrastructure_file_system_standard"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
transition_application.workspace = true
transition_core_link.workspace = true

[lints]
workspace = true
```

Create `crates/transition/infrastructure/file_system/standard/README.md`:

```markdown
# transition_infrastructure_file_system_standard

The adapter of the port `file_system` over the standard library: it reads what is at a path,
writes a link through a temporary link renamed onto its path, so a link is replaced at once,
removes an entry, reads a text, copies a file once, and writes a text through a temporary file
renamed onto its path.
```

Create `crates/transition/infrastructure/file_system/standard/src/error/mod.rs`:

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

Create `crates/transition/infrastructure/file_system/standard/src/lib.rs`:

```text
mod error;

use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::symlink;
use std::path::Path;

use transition_application::port::file_system;
use transition_core_link::link::Link;
use transition_core_link::presence::Presence;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct FileSystem;

impl From<()> for FileSystem {
    fn from((): ()) -> Self {
        Self
    }
}

fn path_error(path: &str, source: &std::io::Error) -> Error {
    Error {
        path: path.to_owned(),
        description: source.to_string(),
    }
}

fn try_create_parent(path: &str) -> Result<(), Error> {
    let file_path = Path::new(path);
    match file_path.parent() {
        Some(parent) => fs::create_dir_all(parent).map_err(|source| path_error(path, &source)),
        None => Ok(()),
    }
}

fn try_remove_leftover(path: &str) -> Result<(), Error> {
    match fs::remove_file(path) {
        Ok(()) => Ok(()),
        Err(source) if source.kind() == ErrorKind::NotFound => Ok(()),
        Err(source) => Err(path_error(path, &source)),
    }
}

impl file_system::FileSystem for FileSystem {
    type Error = Error;

    fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error> {
        let metadata = match fs::symlink_metadata(path) {
            Ok(metadata) => metadata,
            Err(source) if source.kind() == ErrorKind::NotFound => return Ok(Presence::Absence),
            Err(source) => return Err(path_error(path, &source)),
        };
        if !metadata.file_type().is_symlink() {
            return Ok(Presence::Entry);
        }
        let target_path = fs::read_link(path).map_err(|source| path_error(path, &source))?;
        let target = target_path.display().to_string();
        Ok(Presence::Link { target })
    }

    fn try_create_link(&self, link: &Link) -> Result<(), Self::Error> {
        let path = link.path();
        let target = link.target();
        let temporary_path = format!("{path}.cymenixos-link");
        try_create_parent(path)?;
        try_remove_leftover(&temporary_path)?;
        symlink(target, &temporary_path).map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, path).map_err(|source| path_error(path, &source))
    }

    fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error> {
        try_remove_leftover(path)
    }

    fn try_read_text(&self, path: &str) -> Result<String, Self::Error> {
        fs::read_to_string(path).map_err(|source| path_error(path, &source))
    }

    fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error> {
        let target_presence = Path::new(target).exists();
        if target_presence {
            return Ok(());
        }
        let temporary_path = format!("{target}.cymenixos-copy");
        try_create_parent(target)?;
        fs::copy(source, &temporary_path).map_err(|error| path_error(source, &error))?;
        fs::rename(&temporary_path, target).map_err(|error| path_error(target, &error))
    }

    fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error> {
        let temporary_path = format!("{path}.cymenixos-text");
        try_create_parent(path)?;
        fs::write(&temporary_path, text).map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, path).map_err(|source| path_error(path, &source))
    }
}
```

Create `crates/transition/infrastructure/plan_runner/child_process/Cargo.toml`:

```text
[package]
name = "transition_infrastructure_plan_runner_child_process"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
transition_application.workspace = true

[lints]
workspace = true
```

Create `crates/transition/infrastructure/plan_runner/child_process/README.md`:

```markdown
# transition_infrastructure_plan_runner_child_process

The adapter of the port `plan_runner` that starts a plan as a program, since a plan is an
executable, waits until it ends, and reports every status but success as an error.
```

Create `crates/transition/infrastructure/plan_runner/child_process/src/error/mod.rs`:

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

Create `crates/transition/infrastructure/plan_runner/child_process/src/lib.rs`:

```text
mod error;

use std::process::Command;

use transition_application::port::plan_runner;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PlanRunner;

impl From<()> for PlanRunner {
    fn from((): ()) -> Self {
        Self
    }
}

impl plan_runner::PlanRunner for PlanRunner {
    type Error = Error;

    fn try_follow_plan(&self, path: &str) -> Result<(), Self::Error> {
        let mut command = Command::new(path);
        let status = command.status().map_err(|source| Error {
            path: path.to_owned(),
            description: source.to_string(),
        })?;
        if status.success() {
            Ok(())
        } else {
            Err(Error {
                path: path.to_owned(),
                description: status.to_string(),
            })
        }
    }
}
```

Create `crates/transition/infrastructure/profile_store/nix_profile/Cargo.toml`:

```text
[package]
name = "transition_infrastructure_profile_store_nix_profile"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
transition_application.workspace = true

[lints]
workspace = true
```

Create `crates/transition/infrastructure/profile_store/nix_profile/README.md`:

```markdown
# transition_infrastructure_profile_store_nix_profile

The adapter of the port `profile_store` over a profile of Nix in
`/nix/var/nix/profiles/cymenixos`: every generation is a link `machine-<number>-link`, which retains
it from the collection of garbage, and `machine` names the newest. A generation equal to the
newest adds no link.
```

Create `crates/transition/infrastructure/profile_store/nix_profile/src/error/mod.rs`:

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

Create `crates/transition/infrastructure/profile_store/nix_profile/src/lib.rs`:

```text
mod error;

use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::symlink;
use std::path::PathBuf;

use transition_application::port::profile_store;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
struct ProfileLink {
    number: u64,
    target: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ProfileStore {
    directory: PathBuf,
}

impl From<()> for ProfileStore {
    fn from((): ()) -> Self {
        let directory = PathBuf::from("/nix/var/nix/profiles/cymenixos");
        Self { directory }
    }
}

impl From<PathBuf> for ProfileStore {
    fn from(directory: PathBuf) -> Self {
        Self { directory }
    }
}

impl ProfileStore {
    fn directory_error(&self, source: &std::io::Error) -> Error {
        Error {
            path: self.directory.display().to_string(),
            description: source.to_string(),
        }
    }

    fn try_read_profile_links(&self) -> Result<Vec<ProfileLink>, Error> {
        let entries = match fs::read_dir(&self.directory) {
            Ok(entries) => entries,
            Err(source) if source.kind() == ErrorKind::NotFound => return Ok(Vec::new()),
            Err(source) => return Err(self.directory_error(&source)),
        };
        let mut profile_links = Vec::new();
        for entry in entries {
            let entry = entry.map_err(|source| self.directory_error(&source))?;
            let file_name = entry.file_name().to_string_lossy().to_string();
            let Some(index_text) = file_name
                .strip_prefix("machine-")
                .and_then(|remainder| remainder.strip_suffix("-link"))
            else {
                continue;
            };
            let Ok(number) = index_text.parse::<u64>() else {
                continue;
            };
            let entry_path = entry.path();
            let target =
                fs::read_link(&entry_path).map_err(|source| self.directory_error(&source))?;
            let target_text = target.display().to_string();
            profile_links.push(ProfileLink {
                number,
                target: target_text,
            });
        }
        profile_links.sort();
        Ok(profile_links)
    }
}

impl profile_store::ProfileStore for ProfileStore {
    type Error = Error;

    fn try_add_generation(&self, path: &str) -> Result<(), Self::Error> {
        let profile_links = self.try_read_profile_links()?;
        let newest_presence = profile_links
            .last()
            .is_some_and(|profile_link| profile_link.target == path);
        if newest_presence {
            return Ok(());
        }
        let next_index = profile_links
            .last()
            .map_or(1, |profile_link| profile_link.number + 1);
        fs::create_dir_all(&self.directory).map_err(|source| self.directory_error(&source))?;
        let link_path = self.directory.join(format!("machine-{next_index}-link"));
        symlink(path, &link_path).map_err(|source| self.directory_error(&source))?;
        let temporary_path = self.directory.join("machine.cymenixos-link");
        match fs::remove_file(&temporary_path) {
            Ok(()) => {}
            Err(source) if source.kind() == ErrorKind::NotFound => {}
            Err(source) => return Err(self.directory_error(&source)),
        }
        let link_name = format!("machine-{next_index}-link");
        symlink(&link_name, &temporary_path).map_err(|source| self.directory_error(&source))?;
        let profile_path = self.directory.join("machine");
        fs::rename(&temporary_path, &profile_path).map_err(|source| self.directory_error(&source))
    }

    fn try_list_generations(&self) -> Result<Vec<String>, Self::Error> {
        let profile_links = self.try_read_profile_links()?;
        Ok(profile_links
            .into_iter()
            .map(|profile_link| profile_link.target)
            .collect())
    }
}
```

Create `crates/transition/infrastructure/record_reader/json_file/Cargo.toml`:

```text
[package]
name = "transition_infrastructure_record_reader_json_file"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
transition_application.workspace = true
transition_core_account.workspace = true
transition_core_generation.workspace = true
transition_core_link.workspace = true
serde.workspace = true
serde_json.workspace = true

[lints]
workspace = true
```

Create `crates/transition/infrastructure/record_reader/json_file/README.md`:

```markdown
# transition_infrastructure_record_reader_json_file

The adapter of the port `record_reader` that reads the records of a generation from its files of
JSON: `configuration.json`, `accounts.json`, `boot.json` and `manifest.json`.
```

Create `crates/transition/infrastructure/record_reader/json_file/src/account_document/mod.rs`:

```text
use serde::Deserialize;
use transition_core_account::account::Account;
use transition_core_account::account::AccountParts;
use transition_core_account::identifier_source::IdentifierSource;
use transition_core_account::password_source::PasswordSource;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct AccountDocument {
    name: String,
    home: String,
    shell: String,
    #[serde(default)]
    identifier: Option<u32>,
    #[serde(default)]
    password_file: Option<String>,
}

impl From<AccountDocument> for Account {
    fn from(document: AccountDocument) -> Self {
        let AccountDocument {
            name,
            home,
            shell,
            identifier,
            password_file,
        } = document;
        let identifier_source = identifier.map_or(IdentifierSource::Allocation, |number| {
            IdentifierSource::Fixed { number }
        });
        let password_source = password_file.map_or(PasswordSource::Lock, |path| {
            PasswordSource::HashFile { path }
        });
        let parts = AccountParts {
            name,
            home,
            shell,
            identifier_source,
            password_source,
        };
        Self::from(parts)
    }
}
```

Create `crates/transition/infrastructure/record_reader/json_file/src/boot_document/mod.rs`:

```text
use serde::Deserialize;
use transition_application::boot_record::BootRecord;
use transition_application::boot_record::BootRecordParts;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct BootDocument {
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
    menu_path: String,
    menu_header: String,
    entry_template: String,
    boot_directory: String,
    boot_mount_point: String,
}

impl From<BootDocument> for BootRecord {
    fn from(document: BootDocument) -> Self {
        let BootDocument {
            kernel,
            initramfs,
            parameters,
            menu_path,
            menu_header,
            entry_template,
            boot_directory,
            boot_mount_point,
        } = document;
        let parts = BootRecordParts {
            kernel,
            initramfs,
            parameters,
            menu_path,
            menu_header,
            entry_template,
            boot_directory,
            boot_mount_point,
        };
        Self::from(parts)
    }
}
```

Create `crates/transition/infrastructure/record_reader/json_file/src/error/mod.rs`:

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

Create `crates/transition/infrastructure/record_reader/json_file/src/lib.rs`:

```text
mod account_document;
mod boot_document;
mod error;
mod link_document;
mod manifest_document;

use std::fs;

use serde::de::DeserializeOwned;
use transition_application::boot_record::BootRecord;
use transition_application::port::record_reader;
use transition_core_account::account::Account;
use transition_core_generation::manifest::Manifest;
use transition_core_generation::manifest_entry::ManifestEntry;
use transition_core_link::link::Link;

use account_document::AccountDocument;
use boot_document::BootDocument;
pub use error::Error;
pub use link_document::LinkDocument;
use manifest_document::ManifestDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct RecordReader;

impl From<()> for RecordReader {
    fn from((): ()) -> Self {
        Self
    }
}

fn try_decode<T: DeserializeOwned>(path: &str) -> Result<T, Error> {
    let text = fs::read_to_string(path).map_err(|source| Error {
        path: path.to_owned(),
        description: source.to_string(),
    })?;
    serde_json::from_str(&text).map_err(|source| Error {
        path: path.to_owned(),
        description: source.to_string(),
    })
}

impl record_reader::RecordReader for RecordReader {
    type Error = Error;

    fn try_read_links(&self, path: &str) -> Result<Vec<Link>, Self::Error> {
        let documents: Vec<LinkDocument> = try_decode(path)?;
        Ok(documents.into_iter().map(Into::into).collect())
    }

    fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error> {
        let documents: Vec<AccountDocument> = try_decode(path)?;
        Ok(documents.into_iter().map(Into::into).collect())
    }

    fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error> {
        let document: BootDocument = try_decode(path)?;
        Ok(document.into())
    }

    fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error> {
        let documents: Vec<ManifestDocument> = try_decode(path)?;
        let entries: Vec<ManifestEntry> = documents.into_iter().map(Into::into).collect();
        Ok(Manifest::from(entries))
    }
}
```

Create `crates/transition/infrastructure/record_reader/json_file/src/link_document/mod.rs`:

```text
use serde::Deserialize;
use serde::Serialize;
use transition_core_link::link::Link;
use transition_core_link::link::LinkParts;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct LinkDocument {
    path: String,
    target: String,
}

impl From<LinkDocument> for Link {
    fn from(document: LinkDocument) -> Self {
        let LinkDocument { path, target } = document;
        let parts = LinkParts { path, target };
        Self::from(parts)
    }
}

impl From<&Link> for LinkDocument {
    fn from(link: &Link) -> Self {
        let path = link.path().to_owned();
        let target = link.target().to_owned();
        Self { path, target }
    }
}
```

Create `crates/transition/infrastructure/record_reader/json_file/src/manifest_document/mod.rs`:

```text
use std::collections::BTreeMap;

use serde::Deserialize;
use transition_core_generation::cost::Cost;
use transition_core_generation::manifest_entry::ManifestEntry;
use transition_core_generation::manifest_entry::ManifestEntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum CostDocument {
    Activation,
    Reboot,
    Migration,
    Installation,
}

impl From<CostDocument> for Cost {
    fn from(document: CostDocument) -> Self {
        match document {
            CostDocument::Activation => Self::Activation,
            CostDocument::Reboot => Self::Reboot,
            CostDocument::Migration => Self::Migration,
            CostDocument::Installation => Self::Installation,
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
pub struct ManifestDocument {
    port_name: String,
    adapter_name: String,
    digest: String,
    adapter_cost: CostDocument,
    #[serde(default)]
    setting_costs: BTreeMap<String, CostDocument>,
}

impl From<ManifestDocument> for ManifestEntry {
    fn from(document: ManifestDocument) -> Self {
        let ManifestDocument {
            port_name,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        } = document;
        let parts = ManifestEntryParts {
            port_name,
            adapter_name,
            digest,
            adapter_cost: adapter_cost.into(),
            setting_costs: setting_costs.into_values().map(Into::into).collect(),
        };
        Self::from(parts)
    }
}
```

Create `crates/transition/infrastructure/state_store/file_system/Cargo.toml`:

```text
[package]
name = "transition_infrastructure_state_store_file_system"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
transition_application.workspace = true
transition_core_account.workspace = true
transition_core_link.workspace = true
serde.workspace = true
serde_json.workspace = true

[lints]
workspace = true
```

Create `crates/transition/infrastructure/state_store/file_system/README.md`:

```markdown
# transition_infrastructure_state_store_file_system

The adapter of the port `state_store`: the links the last activation managed and the allocation of
the identifiers of the accounts in `/var/lib/cymenixos`, which survive a start, and the link to the
current generation in `/run/cymenixos`, which a start forgets.
```

Create `crates/transition/infrastructure/state_store/file_system/src/error/mod.rs`:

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

Create `crates/transition/infrastructure/state_store/file_system/src/lib.rs`:

```text
mod error;

use std::collections::BTreeMap;
use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::symlink;
use std::path::PathBuf;

use serde::Deserialize;
use serde::Serialize;
use transition_application::current_generation::CurrentGeneration;
use transition_application::port::state_store;
use transition_core_account::allocation::Allocation;
use transition_core_link::link::Link;
use transition_core_link::link::LinkParts;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize, Serialize)]
struct ManagedLink {
    path: String,
    target: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StateStore {
    state_directory: PathBuf,
    runtime_directory: PathBuf,
}

impl From<()> for StateStore {
    fn from((): ()) -> Self {
        let state_directory = PathBuf::from("/var/lib/cymenixos");
        let runtime_directory = PathBuf::from("/run/cymenixos");
        Self {
            state_directory,
            runtime_directory,
        }
    }
}

fn path_error(path: &std::path::Path, description: &impl core::fmt::Display) -> Error {
    Error {
        path: path.display().to_string(),
        description: description.to_string(),
    }
}

impl StateStore {
    fn try_read_document<T: for<'de> Deserialize<'de> + Default>(
        &self,
        name: &str,
    ) -> Result<T, Error> {
        let path = self.state_directory.join(name);
        let text = match fs::read_to_string(&path) {
            Ok(text) => text,
            Err(source) if source.kind() == ErrorKind::NotFound => return Ok(T::default()),
            Err(source) => return Err(path_error(&path, &source)),
        };
        serde_json::from_str(&text).map_err(|source| path_error(&path, &source))
    }

    fn try_write_document<T: Serialize>(&self, name: &str, document: &T) -> Result<(), Error> {
        let path = self.state_directory.join(name);
        let temporary_path = self.state_directory.join(format!("{name}.cymenixos-state"));
        fs::create_dir_all(&self.state_directory)
            .map_err(|source| path_error(&self.state_directory, &source))?;
        let text =
            serde_json::to_string_pretty(document).map_err(|source| path_error(&path, &source))?;
        fs::write(&temporary_path, text).map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, &path).map_err(|source| path_error(&path, &source))
    }
}

impl state_store::StateStore for StateStore {
    type Error = Error;

    fn try_read_managed_links(&self) -> Result<Vec<Link>, Self::Error> {
        let documents: Vec<ManagedLink> = self.try_read_document("configuration.json")?;
        let links = documents
            .into_iter()
            .map(|document| {
                let ManagedLink { path, target } = document;
                Link::from(LinkParts { path, target })
            })
            .collect();
        Ok(links)
    }

    fn try_write_managed_links(&self, links: &[Link]) -> Result<(), Self::Error> {
        let documents: Vec<ManagedLink> = links
            .iter()
            .map(|link| ManagedLink {
                path: link.path().to_owned(),
                target: link.target().to_owned(),
            })
            .collect();
        self.try_write_document("configuration.json", &documents)
    }

    fn try_read_allocation(&self) -> Result<Allocation, Self::Error> {
        let identifiers: BTreeMap<String, u32> = self.try_read_document("allocation.json")?;
        Ok(Allocation::from(identifiers))
    }

    fn try_write_allocation(&self, allocation: &Allocation) -> Result<(), Self::Error> {
        let identifiers = allocation.identifiers();
        self.try_write_document("allocation.json", identifiers)
    }

    fn try_read_current_generation(&self) -> Result<CurrentGeneration, Self::Error> {
        let path = self.runtime_directory.join("generation");
        match fs::read_link(&path) {
            Ok(target) => {
                let target_text = target.display().to_string();
                Ok(CurrentGeneration::Presence { path: target_text })
            }
            Err(source) if source.kind() == ErrorKind::NotFound => Ok(CurrentGeneration::Absence),
            Err(source) => Err(path_error(&path, &source)),
        }
    }

    fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error> {
        let link_path = self.runtime_directory.join("generation");
        let temporary_path = self.runtime_directory.join("generation.cymenixos-link");
        fs::create_dir_all(&self.runtime_directory)
            .map_err(|source| path_error(&self.runtime_directory, &source))?;
        match fs::remove_file(&temporary_path) {
            Ok(()) => {}
            Err(source) if source.kind() == ErrorKind::NotFound => {}
            Err(source) => return Err(path_error(&temporary_path, &source)),
        }
        symlink(path, &temporary_path).map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, &link_path).map_err(|source| path_error(&link_path, &source))
    }
}
```

Create `crates/transition/application/Cargo.toml`:

```text
[package]
name = "transition_application"
edition.workspace = true
version.workspace = true
publish.workspace = true

[dependencies]
transition_core_account.workspace = true
transition_core_generation.workspace = true
transition_core_link.workspace = true
transition_core_menu.workspace = true

[lints]
workspace = true
```

Create `crates/transition/application/README.md`:

```markdown
# transition_application

The use cases of the transitions of a machine. `activate` synchronizes the managed links of a
generation, realizes its accounts with identifiers that never change, and marks it as the current
generation. `boot` adds a generation to the profile, copies the boot files of every generation of
the profile and writes the menu of the bootloader, newest first, every entry with the parameters
of its record and `init`, the activation of its generation. `switch` refuses a change that
costs more than an activation, installs the boot entry, activates the generation and follows its
plan `switch`. `roll_back` switches to the generation before the current one. The driven ports are
`file_system`, `record_reader`, `state_store`, `account_database`, `profile_store` and
`plan_runner`, which a `composition` names.
```

Create `crates/transition/application/src/boot_record/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootRecord {
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
    menu_path: String,
    menu_header: String,
    entry_template: String,
    boot_directory: String,
    boot_mount_point: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootRecordParts {
    pub kernel: String,
    pub initramfs: String,
    pub parameters: Vec<String>,
    pub menu_path: String,
    pub menu_header: String,
    pub entry_template: String,
    pub boot_directory: String,
    pub boot_mount_point: String,
}

impl From<BootRecordParts> for BootRecord {
    fn from(parts: BootRecordParts) -> Self {
        let BootRecordParts {
            kernel,
            initramfs,
            parameters,
            menu_path,
            menu_header,
            entry_template,
            boot_directory,
            boot_mount_point,
        } = parts;
        Self {
            kernel,
            initramfs,
            parameters,
            menu_path,
            menu_header,
            entry_template,
            boot_directory,
            boot_mount_point,
        }
    }
}

impl BootRecord {
    #[must_use]
    pub fn kernel(&self) -> &str {
        &self.kernel
    }

    #[must_use]
    pub fn initramfs(&self) -> &str {
        &self.initramfs
    }

    #[must_use]
    pub fn parameters(&self) -> &[String] {
        &self.parameters
    }

    #[must_use]
    pub fn menu_path(&self) -> &str {
        &self.menu_path
    }

    #[must_use]
    pub fn menu_header(&self) -> &str {
        &self.menu_header
    }

    #[must_use]
    pub fn entry_template(&self) -> &str {
        &self.entry_template
    }

    #[must_use]
    pub fn boot_directory(&self) -> &str {
        &self.boot_directory
    }

    #[must_use]
    pub fn boot_mount_point(&self) -> &str {
        &self.boot_mount_point
    }
}
```

Create `crates/transition/application/src/composition/mod.rs`:

```text
use crate::port::account_database::AccountDatabase;
use crate::port::file_system::FileSystem;
use crate::port::plan_runner::PlanRunner;
use crate::port::profile_store::ProfileStore;
use crate::port::record_reader::RecordReader;
use crate::port::state_store::StateStore;

pub trait Composition {
    type FileSystem: FileSystem;
    type RecordReader: RecordReader;
    type StateStore: StateStore;
    type AccountDatabase: AccountDatabase;
    type ProfileStore: ProfileStore;
    type PlanRunner: PlanRunner;
}
```

Create `crates/transition/application/src/current_generation/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CurrentGeneration {
    Absence,
    Presence { path: String },
}
```

Create `crates/transition/application/src/error/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Record { path: String, description: String },
    FileSystem { path: String, description: String },
    State { description: String },
    Drift { descriptions: Vec<String> },
    AccountDatabase { description: String },
    Profile { description: String },
    Plan { path: String, description: String },
    CostExcess { cost: String },
    IdentifierAbsence { account_name: String },
    PreviousGenerationAbsence,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Record { path, description } => {
                write!(formatter, "the record {path} cannot be read: {description}")
            }
            Self::FileSystem { path, description } => write!(formatter, "{path}: {description}"),
            Self::State { description } => {
                write!(
                    formatter,
                    "the state of the machine cannot be retained: {description}"
                )
            }
            Self::Drift { descriptions } => {
                let joined = descriptions.join("; ");
                write!(formatter, "the transition refuses to continue: {joined}")
            }
            Self::AccountDatabase { description } => {
                write!(
                    formatter,
                    "the account database cannot be written: {description}"
                )
            }
            Self::Profile { description } => {
                write!(
                    formatter,
                    "the profile of the machine cannot be changed: {description}"
                )
            }
            Self::Plan { path, description } => {
                write!(
                    formatter,
                    "the plan {path} ended with an error: {description}"
                )
            }
            Self::CostExcess { cost } => write!(
                formatter,
                "the change costs {cost}, more than an activation; boot the generation instead"
            ),
            Self::IdentifierAbsence { account_name } => {
                write!(
                    formatter,
                    "the account {account_name} received no identifier"
                )
            }
            Self::PreviousGenerationAbsence => {
                formatter.write_str("the profile has no generation before the current one")
            }
        }
    }
}

impl core::error::Error for Error {}
```

Create `crates/transition/application/src/lib.rs`:

```text
pub mod boot_record;
pub mod composition;
pub mod current_generation;
pub mod port;
pub mod realized_account;
pub mod transition;

mod error;

pub use error::Error;
```

Create `crates/transition/application/src/port/account_database/mod.rs`:

```text
use crate::realized_account::RealizedAccount;

pub trait AccountDatabase {
    type Error: core::error::Error;

    fn try_write_accounts(&self, accounts: &[RealizedAccount]) -> Result<(), Self::Error>;
}
```

Create `crates/transition/application/src/port/file_system/mod.rs`:

```text
use transition_core_link::link::Link;
use transition_core_link::presence::Presence;

pub trait FileSystem {
    type Error: core::error::Error;

    fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error>;

    fn try_create_link(&self, link: &Link) -> Result<(), Self::Error>;

    fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error>;

    fn try_read_text(&self, path: &str) -> Result<String, Self::Error>;

    fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error>;

    fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error>;
}
```

Create `crates/transition/application/src/port/mod.rs`:

```text
pub mod account_database;
pub mod file_system;
pub mod plan_runner;
pub mod profile_store;
pub mod record_reader;
pub mod state_store;
```

Create `crates/transition/application/src/port/plan_runner/mod.rs`:

```text
pub trait PlanRunner {
    type Error: core::error::Error;

    fn try_follow_plan(&self, path: &str) -> Result<(), Self::Error>;
}
```

Create `crates/transition/application/src/port/profile_store/mod.rs`:

```text
pub trait ProfileStore {
    type Error: core::error::Error;

    fn try_add_generation(&self, path: &str) -> Result<(), Self::Error>;

    fn try_list_generations(&self) -> Result<Vec<String>, Self::Error>;
}
```

Create `crates/transition/application/src/port/record_reader/mod.rs`:

```text
use transition_core_account::account::Account;
use transition_core_generation::manifest::Manifest;
use transition_core_link::link::Link;

use crate::boot_record::BootRecord;

pub trait RecordReader {
    type Error: core::error::Error;

    fn try_read_links(&self, path: &str) -> Result<Vec<Link>, Self::Error>;

    fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error>;

    fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error>;

    fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error>;
}
```

Create `crates/transition/application/src/port/state_store/mod.rs`:

```text
use transition_core_account::allocation::Allocation;
use transition_core_link::link::Link;

use crate::current_generation::CurrentGeneration;

pub trait StateStore {
    type Error: core::error::Error;

    fn try_read_managed_links(&self) -> Result<Vec<Link>, Self::Error>;

    fn try_write_managed_links(&self, links: &[Link]) -> Result<(), Self::Error>;

    fn try_read_allocation(&self) -> Result<Allocation, Self::Error>;

    fn try_write_allocation(&self, allocation: &Allocation) -> Result<(), Self::Error>;

    fn try_read_current_generation(&self) -> Result<CurrentGeneration, Self::Error>;

    fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error>;
}
```

Create `crates/transition/application/src/realized_account/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RealizedAccount {
    name: String,
    identifier: u32,
    home: String,
    shell: String,
    password_hash: Option<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RealizedAccountParts {
    pub name: String,
    pub identifier: u32,
    pub home: String,
    pub shell: String,
    pub password_hash: Option<String>,
}

impl From<RealizedAccountParts> for RealizedAccount {
    fn from(parts: RealizedAccountParts) -> Self {
        let RealizedAccountParts {
            name,
            identifier,
            home,
            shell,
            password_hash,
        } = parts;
        Self {
            name,
            identifier,
            home,
            shell,
            password_hash,
        }
    }
}

impl RealizedAccount {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn identifier(&self) -> u32 {
        self.identifier
    }

    #[must_use]
    pub fn home(&self) -> &str {
        &self.home
    }

    #[must_use]
    pub fn shell(&self) -> &str {
        &self.shell
    }

    #[must_use]
    pub fn maybe_password_hash(&self) -> Option<&str> {
        self.password_hash.as_deref()
    }
}
```

Create `crates/transition/application/src/transition/mod.rs`:

```text
use std::collections::BTreeMap;

use transition_core_account::account::Account;
use transition_core_account::allocation::Allocation;
use transition_core_account::allocation::AllocationParts;
use transition_core_account::identifier_source::IdentifierSource;
use transition_core_account::password_source::PasswordSource;
use transition_core_generation::cost::Cost;
use transition_core_link::operation::Operation;
use transition_core_link::synchronization::Synchronization;
use transition_core_link::synchronization::SynchronizationParts;
use transition_core_menu::boot_entry::BootEntry;
use transition_core_menu::boot_entry::BootEntryParts;
use transition_core_menu::menu::Menu;
use transition_core_menu::menu::MenuParts;

use crate::Error;
use crate::composition::Composition;
use crate::current_generation::CurrentGeneration;
use crate::port::account_database::AccountDatabase;
use crate::port::file_system::FileSystem;
use crate::port::plan_runner::PlanRunner;
use crate::port::profile_store::ProfileStore;
use crate::port::record_reader::RecordReader;
use crate::port::state_store::StateStore;
use crate::realized_account::RealizedAccount;
use crate::realized_account::RealizedAccountParts;

pub struct Transition<C: Composition> {
    file_system: C::FileSystem,
    record_reader: C::RecordReader,
    state_store: C::StateStore,
    account_database: C::AccountDatabase,
    profile_store: C::ProfileStore,
    plan_runner: C::PlanRunner,
}

pub struct TransitionParts<C: Composition> {
    pub file_system: C::FileSystem,
    pub record_reader: C::RecordReader,
    pub state_store: C::StateStore,
    pub account_database: C::AccountDatabase,
    pub profile_store: C::ProfileStore,
    pub plan_runner: C::PlanRunner,
}

impl<C: Composition> From<TransitionParts<C>> for Transition<C> {
    fn from(parts: TransitionParts<C>) -> Self {
        let TransitionParts {
            file_system,
            record_reader,
            state_store,
            account_database,
            profile_store,
            plan_runner,
        } = parts;
        Self {
            file_system,
            record_reader,
            state_store,
            account_database,
            profile_store,
            plan_runner,
        }
    }
}

fn record_path(generation: &str, record_name: &str) -> String {
    format!("{generation}/{record_name}")
}

fn record_error(path: &str, description: &impl core::fmt::Display) -> Error {
    Error::Record {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

fn file_system_error(path: &str, description: &impl core::fmt::Display) -> Error {
    Error::FileSystem {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

fn state_error(description: &impl core::fmt::Display) -> Error {
    Error::State {
        description: description.to_string(),
    }
}

fn base_name(path: &str) -> &str {
    path.rsplit('/').next().unwrap_or(path)
}

fn menu_relative_path(system_path: &str, mount_point: &str) -> String {
    let trimmed_mount_point = mount_point.trim_end_matches('/');
    let relative_path = system_path
        .strip_prefix(trimmed_mount_point)
        .unwrap_or(system_path);
    if relative_path.starts_with('/') {
        relative_path.to_owned()
    } else {
        format!("/{relative_path}")
    }
}

impl<C: Composition> Transition<C> {
    pub fn try_activate(&self, generation: &str) -> Result<(), Error> {
        self.try_synchronize_configuration(generation)?;
        self.try_realize_accounts(generation)?;
        self.state_store
            .try_mark_current_generation(generation)
            .map_err(|error| state_error(&error))
    }

    pub fn try_boot(&self, generation: &str) -> Result<(), Error> {
        self.profile_store
            .try_add_generation(generation)
            .map_err(|error| Error::Profile {
                description: error.to_string(),
            })?;
        let generations =
            self.profile_store
                .try_list_generations()
                .map_err(|error| Error::Profile {
                    description: error.to_string(),
                })?;
        let newest_record_path = record_path(generation, "boot.json");
        let newest_record = self
            .record_reader
            .try_read_boot_record(&newest_record_path)
            .map_err(|error| record_error(&newest_record_path, &error))?;
        let mut entries = Vec::new();
        let generation_count = generations.len();
        for (position, generation_path) in generations.iter().enumerate().rev() {
            let entry = self.try_install_boot_files(generation_path, position, generation_count)?;
            entries.push(entry);
        }
        let menu_parts = MenuParts {
            header: newest_record.menu_header().to_owned(),
            entry_template: newest_record.entry_template().to_owned(),
            entries,
        };
        let menu = Menu::from(menu_parts);
        let menu_text = menu.to_string();
        let menu_path = newest_record.menu_path();
        self.file_system
            .try_write_text(menu_path, &menu_text)
            .map_err(|error| file_system_error(menu_path, &error))
    }

    pub fn try_switch(&self, generation: &str) -> Result<Cost, Error> {
        let next_manifest_path = record_path(generation, "manifest.json");
        let next_manifest = self
            .record_reader
            .try_read_manifest(&next_manifest_path)
            .map_err(|error| record_error(&next_manifest_path, &error))?;
        let current = self
            .state_store
            .try_read_current_generation()
            .map_err(|error| state_error(&error))?;
        let cost = match current {
            CurrentGeneration::Absence => Cost::Activation,
            CurrentGeneration::Presence { path } => {
                let current_manifest_path = record_path(&path, "manifest.json");
                let current_manifest = self
                    .record_reader
                    .try_read_manifest(&current_manifest_path)
                    .map_err(|error| record_error(&current_manifest_path, &error))?;
                current_manifest.change_cost(&next_manifest)
            }
        };
        if cost > Cost::Activation {
            return Err(Error::CostExcess {
                cost: cost.to_string(),
            });
        }
        self.try_boot(generation)?;
        self.try_activate(generation)?;
        let plan_path = record_path(generation, "switch");
        self.plan_runner
            .try_follow_plan(&plan_path)
            .map_err(|error| Error::Plan {
                path: plan_path.clone(),
                description: error.to_string(),
            })?;
        Ok(cost)
    }

    pub fn try_roll_back(&self) -> Result<Cost, Error> {
        let generations =
            self.profile_store
                .try_list_generations()
                .map_err(|error| Error::Profile {
                    description: error.to_string(),
                })?;
        let current = self
            .state_store
            .try_read_current_generation()
            .map_err(|error| state_error(&error))?;
        let CurrentGeneration::Presence { path } = current else {
            return Err(Error::PreviousGenerationAbsence);
        };
        let maybe_current_position = generations
            .iter()
            .rposition(|generation| *generation == path);
        let maybe_previous = maybe_current_position
            .and_then(|position| position.checked_sub(1))
            .and_then(|position| generations.get(position));
        let Some(previous) = maybe_previous else {
            return Err(Error::PreviousGenerationAbsence);
        };
        let previous_generation = previous.clone();
        self.try_switch(&previous_generation)
    }

    fn try_install_boot_files(
        &self,
        generation: &str,
        position: usize,
        generation_count: usize,
    ) -> Result<BootEntry, Error> {
        let path = record_path(generation, "boot.json");
        let record = self
            .record_reader
            .try_read_boot_record(&path)
            .map_err(|error| record_error(&path, &error))?;
        let directory = format!("{}/{}", record.boot_directory(), base_name(generation));
        let kernel_path = format!("{directory}/kernel");
        let initramfs_path = format!("{directory}/initramfs");
        self.file_system
            .try_copy_file(record.kernel(), &kernel_path)
            .map_err(|error| file_system_error(&kernel_path, &error))?;
        self.file_system
            .try_copy_file(record.initramfs(), &initramfs_path)
            .map_err(|error| file_system_error(&initramfs_path, &error))?;
        let mount_point = record.boot_mount_point();
        let number = position + 1;
        let title = if number == generation_count {
            format!("cymenixos {number}")
        } else {
            format!("cymenixos {number} of {generation_count}")
        };
        let mut parameters = record.parameters().to_vec();
        let init_parameter = format!("init={generation}/activation");
        parameters.push(init_parameter);
        let parts = BootEntryParts {
            title,
            kernel: menu_relative_path(&kernel_path, mount_point),
            initramfs: menu_relative_path(&initramfs_path, mount_point),
            parameters,
        };
        Ok(BootEntry::from(parts))
    }

    fn try_synchronize_configuration(&self, generation: &str) -> Result<(), Error> {
        let path = record_path(generation, "configuration.json");
        let desired_links = self
            .record_reader
            .try_read_links(&path)
            .map_err(|error| record_error(&path, &error))?;
        let previous_links = self
            .state_store
            .try_read_managed_links()
            .map_err(|error| state_error(&error))?;
        let mut presences = BTreeMap::new();
        for link in desired_links.iter().chain(previous_links.iter()) {
            let link_path = link.path();
            let presence = self
                .file_system
                .try_read_presence(link_path)
                .map_err(|error| file_system_error(link_path, &error))?;
            presences.insert(link_path.to_owned(), presence);
        }
        let stored_links = desired_links.clone();
        let parts = SynchronizationParts {
            desired_links,
            previous_links,
            presences,
        };
        let synchronization = Synchronization::try_from(parts).map_err(|errors| Error::Drift {
            descriptions: errors.iter().map(ToString::to_string).collect(),
        })?;
        for operation in synchronization.operations() {
            self.try_apply_operation(operation)?;
        }
        self.state_store
            .try_write_managed_links(&stored_links)
            .map_err(|error| state_error(&error))
    }

    fn try_apply_operation(&self, operation: &Operation) -> Result<(), Error> {
        match operation {
            Operation::Creation { link } | Operation::Replacement { link } => self
                .file_system
                .try_create_link(link)
                .map_err(|error| file_system_error(link.path(), &error)),
            Operation::Removal { path } => self
                .file_system
                .try_remove_entry(path)
                .map_err(|error| file_system_error(path, &error)),
        }
    }

    fn try_realize_accounts(&self, generation: &str) -> Result<(), Error> {
        let path = record_path(generation, "accounts.json");
        let accounts = self
            .record_reader
            .try_read_accounts(&path)
            .map_err(|error| record_error(&path, &error))?;
        let previous_allocation = self
            .state_store
            .try_read_allocation()
            .map_err(|error| state_error(&error))?;
        let account_names = accounts
            .iter()
            .map(|account| account.name().to_owned())
            .collect();
        let mut fixed_identifiers = BTreeMap::new();
        for account in &accounts {
            if let IdentifierSource::Fixed { number } = account.identifier_source() {
                let account_name = account.name().to_owned();
                fixed_identifiers.insert(account_name, number);
            }
        }
        let allocation_parts = AllocationParts {
            previous_allocation,
            account_names,
            fixed_identifiers,
        };
        let allocation = Allocation::from(allocation_parts);
        let mut realized_accounts = Vec::new();
        for account in &accounts {
            let realized_account = self.try_realize_account(account, &allocation)?;
            realized_accounts.push(realized_account);
        }
        self.account_database
            .try_write_accounts(&realized_accounts)
            .map_err(|error| Error::AccountDatabase {
                description: error.to_string(),
            })?;
        self.state_store
            .try_write_allocation(&allocation)
            .map_err(|error| state_error(&error))
    }

    fn try_realize_account(
        &self,
        account: &Account,
        allocation: &Allocation,
    ) -> Result<RealizedAccount, Error> {
        let name = account.name();
        let identifier =
            allocation
                .maybe_identifier(name)
                .ok_or_else(|| Error::IdentifierAbsence {
                    account_name: name.to_owned(),
                })?;
        let password_hash = match account.password_source() {
            PasswordSource::Lock => None,
            PasswordSource::HashFile { path } => {
                let text = self
                    .file_system
                    .try_read_text(path)
                    .map_err(|error| file_system_error(path, &error))?;
                let hash = text.trim().to_owned();
                Some(hash)
            }
        };
        let parts = RealizedAccountParts {
            name: name.to_owned(),
            identifier,
            home: account.home().to_owned(),
            shell: account.shell().to_owned(),
            password_hash,
        };
        Ok(RealizedAccount::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use core::fmt;
    use std::sync::Mutex;
    use transition_core_account::account::AccountParts;
    use transition_core_generation::manifest::Manifest;
    use transition_core_generation::manifest_entry::ManifestEntry;
    use transition_core_generation::manifest_entry::ManifestEntryParts;
    use transition_core_link::link::Link;
    use transition_core_link::link::LinkParts;
    use transition_core_link::presence::Presence;

    use crate::boot_record::BootRecord;
    use crate::boot_record::BootRecordParts;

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

        pub fn absence_error(path: &str) -> FixtureError {
            FixtureError {
                description: format!("{path} is absent"),
            }
        }

        #[derive(Default)]
        pub struct FileSystemFixture {
            pub links: Mutex<BTreeMap<String, String>>,
            pub texts: Mutex<BTreeMap<String, String>>,
            pub copies: Mutex<Vec<String>>,
        }

        impl FileSystem for FileSystemFixture {
            type Error = FixtureError;

            fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error> {
                let links = self.links.lock().map_err(|_| absence_error(path))?;
                let texts = self.texts.lock().map_err(|_| absence_error(path))?;
                let presence = match (links.get(path), texts.contains_key(path)) {
                    (Some(target), _) => Presence::Link {
                        target: target.clone(),
                    },
                    (None, true) => Presence::Entry,
                    (None, false) => Presence::Absence,
                };
                Ok(presence)
            }

            fn try_create_link(&self, link: &Link) -> Result<(), Self::Error> {
                let mut links = self.links.lock().map_err(|_| absence_error(link.path()))?;
                links.insert(link.path().to_owned(), link.target().to_owned());
                Ok(())
            }

            fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error> {
                let mut links = self.links.lock().map_err(|_| absence_error(path))?;
                links.remove(path);
                Ok(())
            }

            fn try_read_text(&self, path: &str) -> Result<String, Self::Error> {
                let texts = self.texts.lock().map_err(|_| absence_error(path))?;
                texts.get(path).cloned().ok_or_else(|| absence_error(path))
            }

            fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error> {
                let mut copies = self.copies.lock().map_err(|_| absence_error(target))?;
                copies.push(format!("{source} {target}"));
                Ok(())
            }

            fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error> {
                let mut texts = self.texts.lock().map_err(|_| absence_error(path))?;
                texts.insert(path.to_owned(), text.to_owned());
                Ok(())
            }
        }

        #[derive(Default)]
        pub struct RecordReaderFixture {
            pub links: BTreeMap<String, Vec<Link>>,
            pub accounts: BTreeMap<String, Vec<Account>>,
            pub boot_records: BTreeMap<String, BootRecord>,
            pub manifests: BTreeMap<String, Manifest>,
        }

        impl RecordReader for RecordReaderFixture {
            type Error = FixtureError;

            fn try_read_links(&self, path: &str) -> Result<Vec<Link>, Self::Error> {
                self.links
                    .get(path)
                    .cloned()
                    .ok_or_else(|| absence_error(path))
            }

            fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error> {
                self.accounts
                    .get(path)
                    .cloned()
                    .ok_or_else(|| absence_error(path))
            }

            fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error> {
                self.boot_records
                    .get(path)
                    .cloned()
                    .ok_or_else(|| absence_error(path))
            }

            fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error> {
                self.manifests
                    .get(path)
                    .cloned()
                    .ok_or_else(|| absence_error(path))
            }
        }

        #[derive(Default)]
        pub struct StateStoreFixture {
            pub managed_links: Mutex<Vec<Link>>,
            pub allocation: Mutex<Allocation>,
            pub current_generation: Mutex<Option<String>>,
        }

        impl StateStore for StateStoreFixture {
            type Error = FixtureError;

            fn try_read_managed_links(&self) -> Result<Vec<Link>, Self::Error> {
                self.managed_links
                    .lock()
                    .map(|links| links.clone())
                    .map_err(|_| absence_error("links"))
            }

            fn try_write_managed_links(&self, links: &[Link]) -> Result<(), Self::Error> {
                let mut managed_links = self
                    .managed_links
                    .lock()
                    .map_err(|_| absence_error("links"))?;
                *managed_links = links.to_vec();
                Ok(())
            }

            fn try_read_allocation(&self) -> Result<Allocation, Self::Error> {
                self.allocation
                    .lock()
                    .map(|allocation| allocation.clone())
                    .map_err(|_| absence_error("allocation"))
            }

            fn try_write_allocation(&self, allocation: &Allocation) -> Result<(), Self::Error> {
                let mut stored_allocation = self
                    .allocation
                    .lock()
                    .map_err(|_| absence_error("allocation"))?;
                *stored_allocation = allocation.clone();
                Ok(())
            }

            fn try_read_current_generation(&self) -> Result<CurrentGeneration, Self::Error> {
                let current = self
                    .current_generation
                    .lock()
                    .map_err(|_| absence_error("current"))?;
                let generation = match current.as_ref() {
                    Some(path) => CurrentGeneration::Presence { path: path.clone() },
                    None => CurrentGeneration::Absence,
                };
                Ok(generation)
            }

            fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error> {
                let mut current = self
                    .current_generation
                    .lock()
                    .map_err(|_| absence_error("current"))?;
                *current = Some(path.to_owned());
                Ok(())
            }
        }

        #[derive(Default)]
        pub struct AccountDatabaseFixture {
            pub accounts: Mutex<Vec<RealizedAccount>>,
        }

        impl AccountDatabase for AccountDatabaseFixture {
            type Error = FixtureError;

            fn try_write_accounts(&self, accounts: &[RealizedAccount]) -> Result<(), Self::Error> {
                let mut stored_accounts = self
                    .accounts
                    .lock()
                    .map_err(|_| absence_error("accounts"))?;
                *stored_accounts = accounts.to_vec();
                Ok(())
            }
        }

        #[derive(Default)]
        pub struct ProfileStoreFixture {
            pub generations: Mutex<Vec<String>>,
        }

        impl ProfileStore for ProfileStoreFixture {
            type Error = FixtureError;

            fn try_add_generation(&self, path: &str) -> Result<(), Self::Error> {
                let mut generations = self
                    .generations
                    .lock()
                    .map_err(|_| absence_error("profile"))?;
                if generations.last().map(String::as_str) != Some(path) {
                    generations.push(path.to_owned());
                }
                Ok(())
            }

            fn try_list_generations(&self) -> Result<Vec<String>, Self::Error> {
                self.generations
                    .lock()
                    .map(|generations| generations.clone())
                    .map_err(|_| absence_error("profile"))
            }
        }

        #[derive(Default)]
        pub struct PlanRunnerFixture {
            pub plans: Mutex<Vec<String>>,
        }

        impl PlanRunner for PlanRunnerFixture {
            type Error = FixtureError;

            fn try_follow_plan(&self, path: &str) -> Result<(), Self::Error> {
                let mut plans = self.plans.lock().map_err(|_| absence_error(path))?;
                plans.push(path.to_owned());
                Ok(())
            }
        }

        pub struct CompositionFixture;

        impl Composition for CompositionFixture {
            type FileSystem = FileSystemFixture;
            type RecordReader = RecordReaderFixture;
            type StateStore = StateStoreFixture;
            type AccountDatabase = AccountDatabaseFixture;
            type ProfileStore = ProfileStoreFixture;
            type PlanRunner = PlanRunnerFixture;
        }

        pub fn link_factory(path: &str, target: &str) -> Link {
            let parts = LinkParts {
                path: path.to_owned(),
                target: target.to_owned(),
            };
            Link::from(parts)
        }

        pub fn manifest_factory(kernel_digest: &str) -> Manifest {
            let parts = ManifestEntryParts {
                port_name: "startup.kernel".to_owned(),
                adapter_name: "linux".to_owned(),
                digest: kernel_digest.to_owned(),
                adapter_cost: Cost::Reboot,
                setting_costs: vec![Cost::Reboot],
            };
            Manifest::from(vec![ManifestEntry::from(parts)])
        }

        pub fn boot_record_factory(generation: &str) -> BootRecord {
            let parts = BootRecordParts {
                kernel: format!("{generation}/kernel"),
                initramfs: format!("{generation}/initramfs"),
                parameters: Vec::new(),
                menu_path: "/boot/grub/grub.cfg".to_owned(),
                menu_header: "set timeout=1\n".to_owned(),
                entry_template: "entry @title@ @kernel@ @parameters@\n".to_owned(),
                boot_directory: "/boot/cymenixos".to_owned(),
                boot_mount_point: "/".to_owned(),
            };
            BootRecord::from(parts)
        }

        pub fn records_factory(generations: &[(&str, &str)]) -> RecordReaderFixture {
            let mut records = RecordReaderFixture::default();
            for (generation, kernel_digest) in generations {
                let generation_text = (*generation).to_owned();
                records.links.insert(
                    format!("{generation_text}/configuration.json"),
                    vec![link_factory(
                        "/etc/hostname",
                        &format!("{generation_text}/hostname"),
                    )],
                );
                let account_parts = AccountParts {
                    name: "clemens".to_owned(),
                    home: "/home/clemens".to_owned(),
                    shell: "/bin/zsh".to_owned(),
                    identifier_source: IdentifierSource::Allocation,
                    password_source: PasswordSource::HashFile {
                        path: "/persist/password".to_owned(),
                    },
                };
                records.accounts.insert(
                    format!("{generation_text}/accounts.json"),
                    vec![Account::from(account_parts)],
                );
                records.boot_records.insert(
                    format!("{generation_text}/boot.json"),
                    boot_record_factory(&generation_text),
                );
                records.manifests.insert(
                    format!("{generation_text}/manifest.json"),
                    manifest_factory(kernel_digest),
                );
            }
            records
        }

        pub fn transition_factory(records: RecordReaderFixture) -> Transition<CompositionFixture> {
            let file_system = FileSystemFixture::default();
            if let Ok(mut texts) = file_system.texts.lock() {
                texts.insert("/persist/password".to_owned(), "$y$hash\n".to_owned());
            }
            let parts = TransitionParts {
                file_system,
                record_reader: records,
                state_store: StateStoreFixture::default(),
                account_database: AccountDatabaseFixture::default(),
                profile_store: ProfileStoreFixture::default(),
                plan_runner: PlanRunnerFixture::default(),
            };
            Transition::from(parts)
        }
    }

    #[test]
    fn an_activation_links_the_configuration_realizes_the_accounts_and_marks_the_generation() {
        let records = fixture::records_factory(&[("/nix/store/a-generation", "a")]);
        let transition = fixture::transition_factory(records);

        let outcome = transition.try_activate("/nix/store/a-generation");

        let links = transition
            .file_system
            .links
            .lock()
            .map(|links| links.clone())
            .unwrap_or_default();
        let accounts = transition
            .account_database
            .accounts
            .lock()
            .map(|accounts| accounts.clone())
            .unwrap_or_default();
        let current = transition
            .state_store
            .current_generation
            .lock()
            .map(|current| current.clone())
            .unwrap_or_default();
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            links.get("/etc/hostname").map(String::as_str),
            Some("/nix/store/a-generation/hostname")
        );
        assert_eq!(
            accounts.first().map(RealizedAccount::identifier),
            Some(1000)
        );
        assert_eq!(
            accounts
                .first()
                .and_then(RealizedAccount::maybe_password_hash),
            Some("$y$hash")
        );
        assert_eq!(current.as_deref(), Some("/nix/store/a-generation"));
    }

    #[test]
    fn an_activation_refuses_a_managed_path_changed_by_hand() {
        let records = fixture::records_factory(&[("/nix/store/b-generation", "b")]);
        let transition = fixture::transition_factory(records);
        if let Ok(mut managed_links) = transition.state_store.managed_links.lock() {
            managed_links.push(fixture::link_factory(
                "/etc/hostname",
                "/nix/store/a-generation/hostname",
            ));
        }
        if let Ok(mut texts) = transition.file_system.texts.lock() {
            texts.insert("/etc/hostname".to_owned(), "edited".to_owned());
        }

        let outcome = transition.try_activate("/nix/store/b-generation");

        assert!(matches!(outcome, Err(Error::Drift { .. })));
    }

    #[test]
    fn a_boot_writes_the_menu_with_every_generation_newest_first() {
        let records = fixture::records_factory(&[
            ("/nix/store/a-generation", "a"),
            ("/nix/store/b-generation", "b"),
        ]);
        let transition = fixture::transition_factory(records);

        let first = transition.try_boot("/nix/store/a-generation");
        let second = transition.try_boot("/nix/store/b-generation");

        let texts = transition
            .file_system
            .texts
            .lock()
            .map(|texts| texts.clone())
            .unwrap_or_default();
        let menu = texts
            .get("/boot/grub/grub.cfg")
            .cloned()
            .unwrap_or_default();
        let expectation = "set timeout=1\nentry cymenixos 2 /boot/cymenixos/b-generation/kernel init=/nix/store/b-generation/activation\nentry cymenixos 1 of 2 /boot/cymenixos/a-generation/kernel init=/nix/store/a-generation/activation\n";
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(menu, expectation);
    }

    #[test]
    fn a_switch_refuses_a_change_that_costs_a_reboot() {
        let records = fixture::records_factory(&[
            ("/nix/store/a-generation", "a"),
            ("/nix/store/b-generation", "b"),
        ]);
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let expectation = Err(Error::CostExcess {
            cost: "a reboot".to_owned(),
        });
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_switch_of_an_equal_kernel_follows_the_plan_of_the_generation() {
        let records = fixture::records_factory(&[
            ("/nix/store/a-generation", "a"),
            ("/nix/store/b-generation", "a"),
        ]);
        let transition = fixture::transition_factory(records);
        let activation = transition.try_activate("/nix/store/a-generation");

        let outcome = transition.try_switch("/nix/store/b-generation");

        let plans = transition
            .plan_runner
            .plans
            .lock()
            .map(|plans| plans.clone())
            .unwrap_or_default();
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(plans, vec!["/nix/store/b-generation/switch"]);
    }

    #[test]
    fn a_rollback_switches_to_the_generation_before_the_current_one() {
        let records = fixture::records_factory(&[
            ("/nix/store/a-generation", "a"),
            ("/nix/store/b-generation", "a"),
        ]);
        let transition = fixture::transition_factory(records);
        let first_boot = transition.try_boot("/nix/store/a-generation");
        let second_boot = transition.try_boot("/nix/store/b-generation");
        let activation = transition.try_activate("/nix/store/b-generation");

        let outcome = transition.try_roll_back();

        let plans = transition
            .plan_runner
            .plans
            .lock()
            .map(|plans| plans.clone())
            .unwrap_or_default();
        assert_eq!(first_boot, Ok(()));
        assert_eq!(second_boot, Ok(()));
        assert_eq!(activation, Ok(()));
        assert_eq!(outcome, Ok(Cost::Sameness));
        assert_eq!(plans, vec!["/nix/store/a-generation/switch"]);
    }
}
```

Create `crates/transition/core/account/Cargo.toml`:

```text
[package]
name = "transition_core_account"
edition.workspace = true
version.workspace = true
publish.workspace = true

[lints]
workspace = true
```

Create `crates/transition/core/account/README.md`:

```markdown
# transition_core_account

The domain of the accounts of a machine: every account with its name, its home and the source of
its password, and the allocation of their identifiers. An identifier is allocated once and retained,
so a new allocation retains the identifier of every account the previous one knows and gives every
new account the lowest free identifier from 1000 on.
```

Create `crates/transition/core/account/src/account/mod.rs`:

```text
use crate::identifier_source::IdentifierSource;
use crate::password_source::PasswordSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Account {
    name: String,
    home: String,
    shell: String,
    identifier_source: IdentifierSource,
    password_source: PasswordSource,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AccountParts {
    pub name: String,
    pub home: String,
    pub shell: String,
    pub identifier_source: IdentifierSource,
    pub password_source: PasswordSource,
}

impl From<AccountParts> for Account {
    fn from(parts: AccountParts) -> Self {
        let AccountParts {
            name,
            home,
            shell,
            identifier_source,
            password_source,
        } = parts;
        Self {
            name,
            home,
            shell,
            identifier_source,
            password_source,
        }
    }
}

impl Account {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn home(&self) -> &str {
        &self.home
    }

    #[must_use]
    pub fn shell(&self) -> &str {
        &self.shell
    }

    #[must_use]
    pub fn identifier_source(&self) -> IdentifierSource {
        self.identifier_source
    }

    #[must_use]
    pub fn password_source(&self) -> &PasswordSource {
        &self.password_source
    }
}
```

Create `crates/transition/core/account/src/allocation/mod.rs`:

```text
use std::collections::BTreeMap;
use std::collections::BTreeSet;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Allocation {
    identifiers: BTreeMap<String, u32>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AllocationParts {
    pub previous_allocation: Allocation,
    pub account_names: Vec<String>,
    pub fixed_identifiers: BTreeMap<String, u32>,
}

const FIRST_IDENTIFIER: u32 = 1000;

impl From<BTreeMap<String, u32>> for Allocation {
    fn from(identifiers: BTreeMap<String, u32>) -> Self {
        Self { identifiers }
    }
}

impl From<AllocationParts> for Allocation {
    fn from(parts: AllocationParts) -> Self {
        let AllocationParts {
            previous_allocation,
            account_names,
            fixed_identifiers,
        } = parts;
        let mut identifiers = previous_allocation.identifiers;
        identifiers.extend(fixed_identifiers);
        let mut taken_identifiers: BTreeSet<u32> = identifiers.values().copied().collect();
        let mut candidate = FIRST_IDENTIFIER;
        let mut sorted_names = account_names;
        sorted_names.sort();
        for account_name in sorted_names {
            if identifiers.contains_key(&account_name) {
                continue;
            }
            while taken_identifiers.contains(&candidate) {
                candidate += 1;
            }
            identifiers.insert(account_name, candidate);
            taken_identifiers.insert(candidate);
        }
        Self { identifiers }
    }
}

impl Allocation {
    #[must_use]
    pub fn maybe_identifier(&self, account_name: &str) -> Option<u32> {
        self.identifiers.get(account_name).copied()
    }

    #[must_use]
    pub fn identifiers(&self) -> &BTreeMap<String, u32> {
        &self.identifiers
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn new_accounts_receive_the_lowest_free_identifiers_from_1000_on() {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["clemens".to_owned(), "alice".to_owned()],
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let alice = allocation.maybe_identifier("alice");
        let clemens = allocation.maybe_identifier("clemens");
        assert_eq!(alice, Some(1000));
        assert_eq!(clemens, Some(1001));
    }

    #[test]
    fn an_identifier_is_retained_once_it_is_allocated() {
        let previous_identifiers = BTreeMap::from([("clemens".to_owned(), 1000)]);
        let previous_allocation = Allocation::from(previous_identifiers);
        let parts = AllocationParts {
            previous_allocation,
            account_names: vec!["alice".to_owned(), "clemens".to_owned()],
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let alice = allocation.maybe_identifier("alice");
        let clemens = allocation.maybe_identifier("clemens");
        assert_eq!(clemens, Some(1000));
        assert_eq!(alice, Some(1001));
    }

    #[test]
    fn an_account_that_leaves_retains_its_identifier_from_reuse() {
        let previous_identifiers = BTreeMap::from([("bob".to_owned(), 1000)]);
        let previous_allocation = Allocation::from(previous_identifiers);
        let parts = AllocationParts {
            previous_allocation,
            account_names: vec!["alice".to_owned()],
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let alice = allocation.maybe_identifier("alice");
        assert_eq!(alice, Some(1001));
    }

    #[test]
    fn a_fixed_identifier_takes_precedence_and_is_never_allocated_again() {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["root".to_owned(), "alice".to_owned()],
            fixed_identifiers: BTreeMap::from([("root".to_owned(), 0)]),
        };

        let allocation = Allocation::from(parts);

        let root = allocation.maybe_identifier("root");
        let alice = allocation.maybe_identifier("alice");
        assert_eq!(root, Some(0));
        assert_eq!(alice, Some(1000));
    }
}
```

Create `crates/transition/core/account/src/identifier_source/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum IdentifierSource {
    Allocation,
    Fixed { number: u32 },
}
```

Create `crates/transition/core/account/src/lib.rs`:

```text
pub mod account;
pub mod allocation;
pub mod identifier_source;
pub mod password_source;
```

Create `crates/transition/core/account/src/password_source/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PasswordSource {
    Lock,
    HashFile { path: String },
}
```

Create `crates/transition/core/generation/Cargo.toml`:

```text
[package]
name = "transition_core_generation"
edition.workspace = true
version.workspace = true
publish.workspace = true

[lints]
workspace = true
```

Create `crates/transition/core/generation/README.md`:

```markdown
# transition_core_generation

The domain of the manifest of a generation: for every node its port, its adapter, its digest, the
cost of replacing its adapter and the cost of a change of every setting. The cost of the change
from one manifest to the next is the highest cost of any port: replacing an adapter costs the
cost of its port, a change of settings the highest cost of its settings, and no change costs
`Sameness`.
```

Create `crates/transition/core/generation/src/cost/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum Cost {
    #[default]
    Sameness,
    Activation,
    Reboot,
    Migration,
    Installation,
}

impl fmt::Display for Cost {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let name = match self {
            Self::Sameness => "no change",
            Self::Activation => "an activation",
            Self::Reboot => "a reboot",
            Self::Migration => "a migration",
            Self::Installation => "an installation",
        };
        formatter.write_str(name)
    }
}
```

Create `crates/transition/core/generation/src/lib.rs`:

```text
pub mod cost;
pub mod manifest;
pub mod manifest_entry;
```

Create `crates/transition/core/generation/src/manifest/mod.rs`:

```text
use std::collections::BTreeMap;
use std::collections::BTreeSet;

use crate::cost::Cost;
use crate::manifest_entry::ManifestEntry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Manifest {
    entries: Vec<ManifestEntry>,
}

impl From<Vec<ManifestEntry>> for Manifest {
    fn from(entries: Vec<ManifestEntry>) -> Self {
        Self { entries }
    }
}

impl Manifest {
    #[must_use]
    pub fn change_cost(&self, next: &Self) -> Cost {
        let current_ports = self.port_entries();
        let next_ports = next.port_entries();
        let port_names: BTreeSet<&str> = current_ports
            .keys()
            .chain(next_ports.keys())
            .copied()
            .collect();
        let mut highest_cost = Cost::Sameness;
        for port_name in port_names {
            let empty: Vec<&ManifestEntry> = Vec::new();
            let current_entries = current_ports.get(port_name).unwrap_or(&empty);
            let next_entries = next_ports.get(port_name).unwrap_or(&empty);
            let cost = Self::port_change_cost(current_entries, next_entries);
            highest_cost = highest_cost.max(cost);
        }
        highest_cost
    }

    fn port_entries(&self) -> BTreeMap<&str, Vec<&ManifestEntry>> {
        let mut entries: BTreeMap<&str, Vec<&ManifestEntry>> = BTreeMap::new();
        for entry in &self.entries {
            let port_name = entry.port_name();
            entries.entry(port_name).or_default().push(entry);
        }
        entries
    }

    fn port_change_cost(
        current_entries: &[&ManifestEntry],
        next_entries: &[&ManifestEntry],
    ) -> Cost {
        let current_adapters: BTreeSet<&str> = current_entries
            .iter()
            .map(|entry| entry.adapter_name())
            .collect();
        let next_adapters: BTreeSet<&str> = next_entries
            .iter()
            .map(|entry| entry.adapter_name())
            .collect();
        let all_entries = current_entries.iter().chain(next_entries.iter());
        if current_adapters != next_adapters {
            return all_entries
                .map(|entry| entry.adapter_cost())
                .max()
                .unwrap_or(Cost::Activation);
        }
        let current_digests: BTreeSet<&str> =
            current_entries.iter().map(|entry| entry.digest()).collect();
        let next_digests: BTreeSet<&str> =
            next_entries.iter().map(|entry| entry.digest()).collect();
        if current_digests == next_digests {
            return Cost::Sameness;
        }
        all_entries
            .map(|entry| entry.setting_cost())
            .max()
            .unwrap_or(Cost::Activation)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::manifest_entry::ManifestEntryParts;

    mod fixture {
        use super::*;

        pub fn entry_factory(
            port_name: &str,
            adapter_name: &str,
            digest: &str,
            adapter_cost: Cost,
            setting_costs: Vec<Cost>,
        ) -> ManifestEntry {
            let parts = ManifestEntryParts {
                port_name: port_name.to_owned(),
                adapter_name: adapter_name.to_owned(),
                digest: digest.to_owned(),
                adapter_cost,
                setting_costs,
            };
            ManifestEntry::from(parts)
        }
    }

    #[test]
    fn equal_manifests_cost_no_change() {
        let entry = fixture::entry_factory(
            "startup.kernel",
            "linux",
            "a",
            Cost::Reboot,
            vec![Cost::Activation],
        );
        let manifest = Manifest::from(vec![entry]);

        let cost = manifest.change_cost(&manifest);

        assert_eq!(cost, Cost::Sameness);
    }

    #[test]
    fn a_change_of_settings_costs_the_highest_cost_of_the_settings() {
        let current = fixture::entry_factory(
            "startup.kernel",
            "linux",
            "a",
            Cost::Reboot,
            vec![Cost::Reboot],
        );
        let next = fixture::entry_factory(
            "startup.kernel",
            "linux",
            "b",
            Cost::Reboot,
            vec![Cost::Reboot],
        );
        let current_manifest = Manifest::from(vec![current]);
        let next_manifest = Manifest::from(vec![next]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Reboot);
    }

    #[test]
    fn a_replaced_adapter_costs_the_cost_of_its_port() {
        let current = fixture::entry_factory(
            "startup.bootloader",
            "grub_bios",
            "a",
            Cost::Migration,
            Vec::new(),
        );
        let next = fixture::entry_factory(
            "startup.bootloader",
            "limine",
            "b",
            Cost::Migration,
            Vec::new(),
        );
        let current_manifest = Manifest::from(vec![current]);
        let next_manifest = Manifest::from(vec![next]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Migration);
    }

    #[test]
    fn a_new_text_editor_costs_an_activation() {
        let kernel =
            fixture::entry_factory("startup.kernel", "linux", "a", Cost::Reboot, Vec::new());
        let editor = fixture::entry_factory(
            "environment.text_editor",
            "zed",
            "z",
            Cost::Activation,
            Vec::new(),
        );
        let current_manifest = Manifest::from(vec![kernel.clone()]);
        let next_manifest = Manifest::from(vec![kernel, editor]);

        let cost = current_manifest.change_cost(&next_manifest);

        assert_eq!(cost, Cost::Activation);
    }
}
```

Create `crates/transition/core/generation/src/manifest_entry/mod.rs`:

```text
use crate::cost::Cost;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ManifestEntry {
    port_name: String,
    adapter_name: String,
    digest: String,
    adapter_cost: Cost,
    setting_costs: Vec<Cost>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ManifestEntryParts {
    pub port_name: String,
    pub adapter_name: String,
    pub digest: String,
    pub adapter_cost: Cost,
    pub setting_costs: Vec<Cost>,
}

impl From<ManifestEntryParts> for ManifestEntry {
    fn from(parts: ManifestEntryParts) -> Self {
        let ManifestEntryParts {
            port_name,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        } = parts;
        Self {
            port_name,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        }
    }
}

impl ManifestEntry {
    #[must_use]
    pub fn port_name(&self) -> &str {
        &self.port_name
    }

    #[must_use]
    pub fn adapter_name(&self) -> &str {
        &self.adapter_name
    }

    #[must_use]
    pub fn digest(&self) -> &str {
        &self.digest
    }

    #[must_use]
    pub fn adapter_cost(&self) -> Cost {
        self.adapter_cost
    }

    #[must_use]
    pub fn setting_cost(&self) -> Cost {
        self.setting_costs
            .iter()
            .copied()
            .max()
            .unwrap_or(Cost::Activation)
    }
}
```

Create `crates/transition/core/link/Cargo.toml`:

```text
[package]
name = "transition_core_link"
edition.workspace = true
version.workspace = true
publish.workspace = true

[lints]
workspace = true
```

Create `crates/transition/core/link/README.md`:

```markdown
# transition_core_link

The domain of managed links: the links a generation states, the links the previous generation
managed, and what is at every path now. A synchronization decides which links to create, to
replace and to remove, and refuses every path a person changed by hand and every foreign file on
a path that becomes managed, so no change of a person drifts away in silence.
```

Create `crates/transition/core/link/src/error/mod.rs`:

```text
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    ManualChange { path: String },
    ForeignEntry { path: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::ManualChange { path } => write!(
                formatter,
                "{path} is managed, and a person changed it by hand; resolve it in the configuration"
            ),
            Self::ForeignEntry { path } => write!(
                formatter,
                "{path} becomes managed, and a foreign entry is there; resolve it in the configuration"
            ),
        }
    }
}

impl core::error::Error for Error {}
```

Create `crates/transition/core/link/src/lib.rs`:

```text
pub mod link;
pub mod operation;
pub mod presence;
pub mod synchronization;

mod error;

pub use error::Error;
```

Create `crates/transition/core/link/src/link/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Link {
    path: String,
    target: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LinkParts {
    pub path: String,
    pub target: String,
}

impl From<LinkParts> for Link {
    fn from(parts: LinkParts) -> Self {
        let LinkParts { path, target } = parts;
        Self { path, target }
    }
}

impl Link {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn target(&self) -> &str {
        &self.target
    }
}
```

Create `crates/transition/core/link/src/operation/mod.rs`:

```text
use crate::link::Link;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Operation {
    Creation { link: Link },
    Replacement { link: Link },
    Removal { path: String },
}
```

Create `crates/transition/core/link/src/presence/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Presence {
    Absence,
    Link { target: String },
    Entry,
}
```

Create `crates/transition/core/link/src/synchronization/mod.rs`:

```text
use std::collections::BTreeMap;

use crate::Error;
use crate::link::Link;
use crate::operation::Operation;
use crate::presence::Presence;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Synchronization {
    operations: Vec<Operation>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SynchronizationParts {
    pub desired_links: Vec<Link>,
    pub previous_links: Vec<Link>,
    pub presences: BTreeMap<String, Presence>,
}

impl TryFrom<SynchronizationParts> for Synchronization {
    type Error = Vec<Error>;

    fn try_from(parts: SynchronizationParts) -> Result<Self, Self::Error> {
        let SynchronizationParts {
            desired_links,
            previous_links,
            presences,
        } = parts;
        let previous_targets: BTreeMap<&str, &str> = previous_links
            .iter()
            .map(|link| (link.path(), link.target()))
            .collect();
        let desired_paths: Vec<&str> = desired_links.iter().map(Link::path).collect();
        let mut operations = Vec::new();
        let mut errors = Vec::new();
        for link in &desired_links {
            let path = link.path();
            let presence = presences.get(path).unwrap_or(&Presence::Absence);
            let maybe_previous_target = previous_targets.get(path).copied();
            match presence {
                Presence::Absence => {
                    let creation_link = link.clone();
                    operations.push(Operation::Creation {
                        link: creation_link,
                    });
                }
                Presence::Link { target } if target == link.target() => {}
                Presence::Link { target } if Some(target.as_str()) == maybe_previous_target => {
                    let replacement_link = link.clone();
                    operations.push(Operation::Replacement {
                        link: replacement_link,
                    });
                }
                Presence::Link { .. } | Presence::Entry => {
                    let error_path = path.to_owned();
                    let error = match maybe_previous_target {
                        Some(_) => Error::ManualChange { path: error_path },
                        None => Error::ForeignEntry { path: error_path },
                    };
                    errors.push(error);
                }
            }
        }
        for previous_link in &previous_links {
            let path = previous_link.path();
            if desired_paths.contains(&path) {
                continue;
            }
            let presence = presences.get(path).unwrap_or(&Presence::Absence);
            match presence {
                Presence::Absence => {}
                Presence::Link { target } if target == previous_link.target() => {
                    let removal_path = path.to_owned();
                    operations.push(Operation::Removal { path: removal_path });
                }
                Presence::Link { .. } | Presence::Entry => {
                    let error_path = path.to_owned();
                    errors.push(Error::ManualChange { path: error_path });
                }
            }
        }
        if errors.is_empty() {
            Ok(Self { operations })
        } else {
            Err(errors)
        }
    }
}

impl Synchronization {
    #[must_use]
    pub fn operations(&self) -> &[Operation] {
        &self.operations
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::link::LinkParts;

    mod fixture {
        use super::*;

        pub fn link_factory(path: &str, target: &str) -> Link {
            let parts = LinkParts {
                path: path.to_owned(),
                target: target.to_owned(),
            };
            Link::from(parts)
        }

        pub fn link_presence_factory(target: &str) -> Presence {
            Presence::Link {
                target: target.to_owned(),
            }
        }
    }

    #[test]
    fn an_absent_path_receives_its_link() {
        let link = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![link.clone()],
            previous_links: Vec::new(),
            presences: BTreeMap::new(),
        };

        let synchronization = Synchronization::try_from(parts);

        let operations = synchronization.map(|value| value.operations().to_vec());
        assert_eq!(operations, Ok(vec![Operation::Creation { link }]));
    }

    #[test]
    fn a_link_of_the_previous_generation_is_replaced() {
        let previous = fixture::link_factory("/etc/hostname", "/nix/store/a-hostname");
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let presence = fixture::link_presence_factory("/nix/store/a-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![desired.clone()],
            previous_links: vec![previous],
            presences: BTreeMap::from([("/etc/hostname".to_owned(), presence)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let operations = synchronization.map(|value| value.operations().to_vec());
        assert_eq!(
            operations,
            Ok(vec![Operation::Replacement { link: desired }])
        );
    }

    #[test]
    fn a_link_already_present_needs_no_operation() {
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let presence = fixture::link_presence_factory("/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![desired],
            previous_links: Vec::new(),
            presences: BTreeMap::from([("/etc/hostname".to_owned(), presence)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let operations = synchronization.map(|value| value.operations().to_vec());
        assert_eq!(operations, Ok(Vec::new()));
    }

    #[test]
    fn a_link_the_generation_no_longer_states_is_removed() {
        let previous = fixture::link_factory("/etc/motd", "/nix/store/a-motd");
        let presence = fixture::link_presence_factory("/nix/store/a-motd");
        let parts = SynchronizationParts {
            desired_links: Vec::new(),
            previous_links: vec![previous],
            presences: BTreeMap::from([("/etc/motd".to_owned(), presence)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let operations = synchronization.map(|value| value.operations().to_vec());
        let expectation = vec![Operation::Removal {
            path: "/etc/motd".to_owned(),
        }];
        assert_eq!(operations, Ok(expectation));
    }

    #[test]
    fn a_managed_path_changed_by_hand_is_an_error() {
        let previous = fixture::link_factory("/etc/hostname", "/nix/store/a-hostname");
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![desired],
            previous_links: vec![previous],
            presences: BTreeMap::from([("/etc/hostname".to_owned(), Presence::Entry)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let expectation = Err(vec![Error::ManualChange {
            path: "/etc/hostname".to_owned(),
        }]);
        assert_eq!(synchronization, expectation);
    }

    #[test]
    fn a_foreign_entry_on_a_path_that_becomes_managed_is_an_error() {
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![desired],
            previous_links: Vec::new(),
            presences: BTreeMap::from([("/etc/hostname".to_owned(), Presence::Entry)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let expectation = Err(vec![Error::ForeignEntry {
            path: "/etc/hostname".to_owned(),
        }]);
        assert_eq!(synchronization, expectation);
    }
}
```

Create `crates/transition/core/menu/Cargo.toml`:

```text
[package]
name = "transition_core_menu"
edition.workspace = true
version.workspace = true
publish.workspace = true

[lints]
workspace = true
```

Create `crates/transition/core/menu/README.md`:

```markdown
# transition_core_menu

The domain of the menu of a bootloader: its header, the template of an entry with the
placeholders `@title@`, `@kernel@`, `@initramfs@` and `@parameters@`, and the boot entries of the
generations, newest first. The menu is text, and the template is data of the bootloader, so this
crate knows no bootloader.
```

Create `crates/transition/core/menu/src/boot_entry/mod.rs`:

```text
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootEntry {
    title: String,
    kernel: String,
    initramfs: String,
    parameters: Vec<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootEntryParts {
    pub title: String,
    pub kernel: String,
    pub initramfs: String,
    pub parameters: Vec<String>,
}

impl From<BootEntryParts> for BootEntry {
    fn from(parts: BootEntryParts) -> Self {
        let BootEntryParts {
            title,
            kernel,
            initramfs,
            parameters,
        } = parts;
        Self {
            title,
            kernel,
            initramfs,
            parameters,
        }
    }
}

impl BootEntry {
    #[must_use]
    pub fn title(&self) -> &str {
        &self.title
    }

    #[must_use]
    pub fn kernel(&self) -> &str {
        &self.kernel
    }

    #[must_use]
    pub fn initramfs(&self) -> &str {
        &self.initramfs
    }

    #[must_use]
    pub fn parameters(&self) -> &[String] {
        &self.parameters
    }
}
```

Create `crates/transition/core/menu/src/lib.rs`:

```text
pub mod boot_entry;
pub mod menu;
```

Create `crates/transition/core/menu/src/menu/mod.rs`:

```text
use core::fmt;

use crate::boot_entry::BootEntry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Menu {
    header: String,
    entry_template: String,
    entries: Vec<BootEntry>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MenuParts {
    pub header: String,
    pub entry_template: String,
    pub entries: Vec<BootEntry>,
}

impl From<MenuParts> for Menu {
    fn from(parts: MenuParts) -> Self {
        let MenuParts {
            header,
            entry_template,
            entries,
        } = parts;
        Self {
            header,
            entry_template,
            entries,
        }
    }
}

impl fmt::Display for Menu {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.header)?;
        for entry in &self.entries {
            let parameters = entry.parameters().join(" ");
            let title = entry.title();
            let kernel = entry.kernel();
            let initramfs = entry.initramfs();
            let text = self
                .entry_template
                .replace("@title@", title)
                .replace("@kernel@", kernel)
                .replace("@initramfs@", initramfs)
                .replace("@parameters@", &parameters);
            formatter.write_str(&text)?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::boot_entry::BootEntryParts;

    #[test]
    fn a_menu_fills_the_template_for_every_entry_after_its_header() {
        let entry_parts = BootEntryParts {
            title: "cymenixos 2".to_owned(),
            kernel: "/boot/a/kernel".to_owned(),
            initramfs: "/boot/a/initramfs".to_owned(),
            parameters: vec![
                "console=ttyS0".to_owned(),
                "init=/nix/store/g/activation".to_owned(),
            ],
        };
        let entry = BootEntry::from(entry_parts);
        let parts = MenuParts {
            header: "set timeout=1\n".to_owned(),
            entry_template: "entry @title@ @kernel@ @initramfs@ @parameters@\n".to_owned(),
            entries: vec![entry],
        };

        let menu = Menu::from(parts);

        let text = menu.to_string();
        let expectation = "set timeout=1\nentry cymenixos 2 /boot/a/kernel /boot/a/initramfs console=ttyS0 init=/nix/store/g/activation\n";
        assert_eq!(text, expectation);
    }
}
```

Create `crates/transition/presentation/command_line/Cargo.toml`:

```text
[package]
name = "transition_presentation_command_line"
edition.workspace = true
version.workspace = true
publish.workspace = true

[[bin]]
name = "cymenixos"
path = "src/main.rs"

[dependencies]
clap.workspace = true
transition_infrastructure_account_database_etc_files.workspace = true
transition_infrastructure_file_system_standard.workspace = true
transition_infrastructure_plan_runner_child_process.workspace = true
transition_infrastructure_profile_store_nix_profile.workspace = true
transition_infrastructure_record_reader_json_file.workspace = true
transition_infrastructure_state_store_file_system.workspace = true
transition_application.workspace = true

[lints]
workspace = true
```

Create `crates/transition/presentation/command_line/README.md`:

```markdown
# transition_presentation_command_line

The program `cymenixos`. `cymenixos activate <entry>` activates the generation of an entry, a
generation or a file directly inside it such as its plan `activation`, while the machine starts; `cymenixos boot <generation>` makes a generation the one the machine
boots next; `cymenixos switch <generation>` switches the running machine to a generation whose
change costs at most an activation; `cymenixos roll-back` switches to the generation before the
current one. Every error reaches the standard error with its reason.
```

Create `crates/transition/presentation/command_line/src/arguments/mod.rs`:

```text
use clap::Parser;
use clap::Subcommand;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Parser)]
#[command(
    name = "cymenixos",
    about = "Activates, boots and switches the generations of a machine"
)]
pub struct Arguments {
    #[command(subcommand)]
    request: Request,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Request {
    Activate { entry: String },
    Boot { generation: String },
    Switch { generation: String },
    RollBack,
}

impl Arguments {
    pub fn request(&self) -> &Request {
        &self.request
    }
}
```

Create `crates/transition/presentation/command_line/src/composition/mod.rs`:

```text
use transition_application::composition;

pub struct Composition;

impl composition::Composition for Composition {
    type FileSystem = transition_infrastructure_file_system_standard::FileSystem;
    type RecordReader = transition_infrastructure_record_reader_json_file::RecordReader;
    type StateStore = transition_infrastructure_state_store_file_system::StateStore;
    type AccountDatabase = transition_infrastructure_account_database_etc_files::AccountDatabase;
    type ProfileStore = transition_infrastructure_profile_store_nix_profile::ProfileStore;
    type PlanRunner = transition_infrastructure_plan_runner_child_process::PlanRunner;
}
```

Create `crates/transition/presentation/command_line/src/main.rs`:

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

Create `crates/transition/presentation/command_line/src/program/mod.rs`:

```text
use std::path::Path;
use std::process::ExitCode;

use transition_application::Error;
use transition_application::transition::Transition;
use transition_application::transition::TransitionParts;

use crate::arguments::Arguments;
use crate::arguments::Request;
use crate::composition::Composition;

pub struct Program {
    request: Request,
    transition: Transition<Composition>,
}

impl From<Arguments> for Program {
    fn from(arguments: Arguments) -> Self {
        let request = arguments.request().clone();
        let parts = TransitionParts {
            file_system: ().into(),
            record_reader: ().into(),
            state_store: ().into(),
            account_database: ().into(),
            profile_store: ().into(),
            plan_runner: ().into(),
        };
        let transition = Transition::from(parts);
        Self {
            request,
            transition,
        }
    }
}

impl Program {
    pub fn exit_code(&self) -> ExitCode {
        let outcome: Result<String, Error> = match &self.request {
            Request::Activate { entry } => {
                let entry_path = Path::new(entry);
                let generation_path = if entry_path.is_dir() {
                    entry_path
                } else {
                    entry_path.parent().unwrap_or(entry_path)
                };
                let generation = generation_path.display().to_string();
                self.transition
                    .try_activate(&generation)
                    .map(|()| format!("activated {generation}"))
            }
            Request::Boot { generation } => self
                .transition
                .try_boot(generation)
                .map(|()| format!("{generation} boots next")),
            Request::Switch { generation } => self
                .transition
                .try_switch(generation)
                .map(|cost| format!("switched to {generation}, which cost {cost}")),
            Request::RollBack => self
                .transition
                .try_roll_back()
                .map(|cost| format!("rolled back, which cost {cost}")),
        };
        match outcome {
            Ok(report) => {
                println!("cymenixos: {report}");
                ExitCode::SUCCESS
            }
            Err(error) => {
                eprintln!("cymenixos: {error}");
                ExitCode::FAILURE
            }
        }
    }
}
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet crates nix Cargo.toml Cargo.lock && alejandra --check crates nix Cargo.toml Cargo.lock`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add crates nix Cargo.toml Cargo.lock && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 82 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add crates nix Cargo.toml Cargo.lock
git commit --message "feat(transition): the program cymenixos that activates, boots, switches and rolls back generations"
```

### Task 2: Logins, program services, transition steps and boot directories in the domain

**Files:**
- Create: `core/login/{default.nix,README.md}`
- Modify: `core/{composition,account,startup,services,generation}/{default.nix,README.md}`, `core/generation/tests/default.nix`, `core/default.nix`, `core/README.md`, `adapter/bootloader/grub_libreboot/{default.nix,README.md}` (replace each whole)

**Interfaces:**
- Consumes: the general domain and the packages of concepts of M3.
- Produces:
  - `composition` takes `account_extensions` beside the extensions of the machine and of the environment, and the structure `account` is open.
  - `login`: the structure `login` with its `password_file`, and its extension of the account.
  - The bootloader states `boot_directory`, `/boot/cymenixos` by default, and `boot_mount_point`, `/` by default, as settings and in its interface; the adapter `grub_libreboot` offers both.
  - `services.program_service`, whose settings are `name`, `steps`, `handoff` and `rescue`, and the location `program_services` of the services.
  - The generation depends on an option of the bootloader, and its activation work gains `transition_steps`, which run on every activation.

- [ ] **Step 1: Write the cases first**

Replace the whole content of `core/generation/tests/default.nix` with:

```nix
{core}: let
  inherit (core) composition generation hardware identity login process services startup storage;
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
    name = "the generation depends on the kernel, the initramfs, the service manager and the bootloader";
    outcome = builtins.attrNames generation.ports.generation.dependencies;
    expectation = ["bootloader" "initramfs" "kernel" "service_manager"];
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
    name = "an account gains its login through an extension of the account";
    outcome = builtins.attrNames (composition {account_extensions = [login.extension];}).account.fields;
    expectation = ["environment" "login"];
  }
  {
    name = "a program service is a plan with its name, its steps, its handoff and its rescue";
    outcome = builtins.attrNames services.ports.program_service.settings.fields;
    expectation = ["handoff" "name" "rescue" "steps"];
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

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add core adapter && nix flake check --print-build-logs`
Expected: exit code 1, with `error: function 'anonymous lambda' called with unexpected argument 'account_extensions'`.

- [ ] **Step 3: Write the implementation**

Create `core/login/README.md`:

```markdown
# Login

How an account logs in on its machine: the `password_file` that contains the hash of its
password, such as a secret the machine decrypts, or none, which locks the password. The
extension adds `login`, an option, to the account.
```

Create `core/login/default.nix`:

```nix
{module_system}: let
  inherit (module_system) structure type;
  login = structure.closed "login" {
    password_file = structure.field (type.option type.text) {default = null;};
  };
in {
  structures = {inherit login;};
  extension.fields.login = structure.field (type.option login) {default = null;};
}
```

Replace the whole content of `core/composition/README.md` with:

```markdown
# Composition

Composes the general domain from the packages of concepts. Every extension states its `fields`
and its `specifications`. The fields of `environment_extensions` extend the open structure
`environment`, and their locations take ports with the marker of an account; the fields of
`machine_extensions` extend the open structure `machine`, beside its `accounts` and its
`authorization`, and their locations take ports with the marker of the machine. The fields of
`account_extensions` extend the open structure `account`, such as its login. A location of the other
authority is an `authority_mismatch`, a location without a marker an `authority_absence`, and both
land in `declaration_errors`, beside the errors of every extension.
```

Replace the whole content of `core/composition/default.nix` with:

```nix
{
  module_system,
  authority,
  account,
  permission,
  error,
}: {
  machine_extensions ? [],
  environment_extensions ? [],
  account_extensions ? [],
}: let
  inherit (module_system) structure type;
  type_item = key: field_type: {
    inherit key;
    type = field_type;
  };
  type_children = parent:
    if parent.type.variant == "structure"
    then map (field_name: type_item "${parent.key}.${field_name}" parent.type.fields.${field_name}.type) (builtins.attrNames parent.type.fields)
    else if builtins.elem parent.type.variant ["option" "list" "map"]
    then [(type_item "${parent.key}/element" parent.type.element)]
    else [];
  structure_key = parent: field_type:
    if field_type.variant == "structure"
    then "structure:${field_type.name}"
    else parent;
  location_ports = field_key: field_type:
    map (entry: entry.type.port) (builtins.filter (entry: entry.type.variant == "adapter") (builtins.genericClosure {
      startSet = [(type_item (structure_key field_key field_type) field_type)];
      operator = parent: map (child: child // {key = structure_key child.key child.type;}) (type_children parent);
    }));
  marker_names = port: map (marker: marker.name) port.markers;
  authority_errors = {
    structure_name,
    expected_marker,
    excluded_marker,
    expectation,
    finding,
  }: fields:
    builtins.concatMap (field_name:
      builtins.concatMap (port:
        if builtins.elem expected_marker.name (marker_names port)
        then []
        else if builtins.elem excluded_marker.name (marker_names port)
        then [
          (error.authority_mismatch {
            inherit structure_name field_name expectation finding;
            port_name = port.name;
          })
        ]
        else [
          (error.authority_absence {
            inherit structure_name field_name;
            port_name = port.name;
          })
        ])
      (location_ports "field:${structure_name}.${field_name}" fields.${field_name}.type))
    (builtins.attrNames fields);
  extended_structure = base: extensions:
    builtins.foldl' (current: extension: builtins.foldl' structure.specification (structure.extension current extension.fields) (extension.specifications or [])) base extensions;
  environment =
    extended_structure (structure.open "environment" {
      authorization = structure.field permission.authorization_structure {default = {};};
    })
    environment_extensions;
  account_structure = extended_structure (account environment) account_extensions;
  machine =
    extended_structure (structure.open "machine" {
      accounts = structure.field (type.map account_structure) {default = {};};
      authorization = structure.field permission.authorization_structure {default = {};};
    })
    machine_extensions;
  environment_authority_errors = builtins.concatMap (extension:
    authority_errors {
      structure_name = "environment";
      expected_marker = authority.account_marker;
      excluded_marker = authority.machine_marker;
      expectation = "an account";
      finding = "the machine";
    }
    extension.fields)
  environment_extensions;
  machine_authority_errors = builtins.concatMap (extension:
    authority_errors {
      structure_name = "machine";
      expected_marker = authority.machine_marker;
      excluded_marker = authority.account_marker;
      expectation = "the machine";
      finding = "an account";
    }
    extension.fields)
  machine_extensions;
in {
  inherit environment machine;
  account = account_structure;
  declaration_errors = environment.declaration_errors ++ account_structure.declaration_errors ++ machine.declaration_errors ++ environment_authority_errors ++ machine_authority_errors;
}
```

Replace the whole content of `core/account/README.md` with:

```markdown
# Account

An account of a machine. Where the configuration of the machine states its `environment`, the
machine declares it and builds it; where it states none, the environment belongs to the account,
which builds and activates it without privilege. The structure is open, so a package of concepts
adds the fields an account needs on a machine, such as its login.
```

Replace the whole content of `core/account/default.nix` with:

```nix
{module_system}: environment: let
  inherit (module_system) structure type;
in
  structure.open "account" {
    environment = structure.field (type.option environment) {default = null;};
  }
```

Replace the whole content of `core/startup/README.md` with:

```markdown
# Startup

The start of a machine. The port `startup.kernel` receives parameters of its command line and
offers its image, its modules, its version and its parameters. The port `startup.initramfs`
depends on the kernel, receives the early work of other ports, the modules to load and the steps
to follow before the root is mounted, and offers its image. The port `startup.bootloader` offers
the path of its menu, the header of the menu and the template of an entry, whose placeholders
`@title@`, `@kernel@`, `@initramfs@` and `@parameters@` a transition fills for every generation,
the directory that receives the boot files of every generation, and the mount point of the file
system the bootloader reads, against which the paths of the menu are relative.
The extension adds `startup`, an option, since a machine that a host starts has none.
```

Replace the whole content of `core/startup/default.nix` with:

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
      boot_directory = structure.field type.text {default = "/boot/cymenixos";};
      boot_mount_point = structure.field type.text {default = "/";};
    };
    interface = structure.closed "bootloader interface" {
      menu_path = structure.field type.text {};
      menu_header = structure.field type.text {};
      entry_template = structure.field type.text {};
      boot_directory = structure.field type.text {};
      boot_mount_point = structure.field type.text {};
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

Replace the whole content of `core/services/README.md` with:

```markdown
# Services

The services of a machine. The port `services.service_manager` receives the work of the system,
its `services` and the `start_steps` that run once while the system starts, and offers the
program that becomes the first process. `services.terminal_login` offers a login on every
terminal it names, `services.device_manager` retains the devices of the machine, and `services.program_service` is a
service of its own, a plan of `steps` with its `handoff` and its `rescue`, for every program a machine runs beside
the services of its adapters. The extension
adds `services`, an option.
```

Replace the whole content of `core/services/default.nix` with:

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
  program_service = port {
    name = "services.program_service";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    settings = structure.closed "program service settings" {
      name = structure.field type.text {};
      steps = structure.field (type.list process.structures.step) {default = [];};
      handoff = structure.field process.structures.invocation {};
      rescue = structure.field (type.option process.structures.invocation) {default = null;};
    };
  };
  services = structure.closed "services" {
    service_manager = structure.field (type.adapter service_manager) {};
    terminal_login = structure.field (type.option (type.adapter terminal_login)) {default = null;};
    device_manager = structure.field (type.option (type.adapter device_manager)) {default = null;};
    program_services = structure.field (type.list (type.adapter program_service)) {default = [];};
  };
in {
  ports = {inherit service_manager terminal_login device_manager program_service;};
  structures = {inherit service system_work services;};
  extension.fields.services = structure.field (type.option services) {default = null;};
}
```

Replace the whole content of `core/generation/README.md` with:

```markdown
# Generation

A generation is what a machine boots and a transition activates. The port `generation` depends on
the kernel, the initramfs, the service manager and the bootloader, if there is one, receives the
work of the activation, its `configuration_files`, its `steps`, which run once while the machine
starts, and its `transition_steps`, which run on every activation, the start and every switch, and
offers its path, the image of its kernel, the image of
its initramfs and the parameters of the kernel its boot entry states. The extension adds
`generation`, an option, which a platform fills with its own adapter.
```

Replace the whole content of `core/generation/default.nix` with:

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
    transition_steps = structure.field (type.list process.structures.step) {default = [];};
  };
  generation = port {
    name = "generation";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
    dependencies = {
      kernel = type.adapter startup.ports.kernel;
      initramfs = type.adapter startup.ports.initramfs;
      service_manager = type.adapter services.ports.service_manager;
      bootloader = type.option (type.adapter startup.ports.bootloader);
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
  login = import ./login {inherit module_system;};
in {
  inherit module_system authority error authentication permission account composition process startup services storage identity hardware generation login;
}
```

Replace the whole content of `core/README.md` with:

```markdown
# Core

The domain. `module_system` knows no machine; beside it, the general domain applies to every
machine: `authority`, `error`, `authentication`, `permission`, `account` and `composition`,
which composes `machine` and `environment` from the packages of concepts. The packages of
concepts are `process`, `startup`, `services`, `storage`, `identity`, `hardware`, `generation`
and `login`, each with its ports, its structures and its extension of the machine or of its
accounts.
`default.nix` gathers them into the value `core`. The code below `core` reaches `builtins` alone.
```

Replace the whole content of `adapter/bootloader/grub_libreboot/README.md` with:

```markdown
# GRUB of Libreboot

The adapter `grub_libreboot` of the port `startup.bootloader`. GRUB already lives in the flash of
the machine as the payload of Libreboot and reads `/boot/grub/grub.cfg`, so the adapter installs
no code and writes the menu alone. Every entry retains the graphics mode of the payload.
```

Replace the whole content of `adapter/bootloader/grub_libreboot/default.nix` with:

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
        inherit (settings) boot_directory boot_mount_point;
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

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet core adapter && alejandra --check core adapter`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core adapter && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 84 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add core adapter
git commit --message "feat(core): logins of accounts, program services, transition steps and the boot directory of a bootloader"
```

### Task 3: The generation with its records, runit with managed links, and the platform with its accounts

**Files:**
- Create: `adapter/program_service/plan_service/{default.nix,README.md}`
- Modify: `adapter/{generation/linux,service_manager/runit,identity/linux,file_system/ext4,initramfs/cpio}/{default.nix,README.md}`, `platform/linux/{default.nix,README.md}`, `platform/linux/disk_image/{default.nix,README.md}`, `platform/linux/tests/default.nix` (replace each whole)

**Interfaces:**
- Consumes: the program `cymenixos` of Task 1 and the domain of Task 2.
- Produces:
  - Every adapter receives `transition_program` beside `core`, `packages` and `plan_file`.
  - The generation `linux` has the settings `accounts` and `manifest`, two texts of JSON, writes the records of Task 1, and follows in its plan `activation` the steps `runtime` and `activation`, which runs `cymenixos activate` with the kernel parameter `init`; its plan `switch` follows the transition steps after two steps of no effect named `runtime` and `activation`.
  - `runit` retains every service as a managed link below `/run/runit/service`, and its stage 2 hands off to `runsvdir` over that directory.
  - The platform assembles twice, states the manifest of the first assembly without the generation in the second, and states root with the identifier 0 and every account of the configuration with its home and the file of its password.
  - `disk_image` takes `extra_paths`, writes the boot files in the boot directory of the bootloader and makes the generation the first of the profile.

- [ ] **Step 1: Write the cases first**

Replace the whole content of `platform/linux/tests/default.nix` with:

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
    name = "a machine runs a program service of its own as a node of its assembly";
    outcome =
      builtins.elem "services.program_service" (map (entry: entry.port_name)
        (platform.machine (configuration
          // {
            services =
              configuration.services
              // {
                program_services = [
                  (adapters.program_service.plan_service {
                    name = "probe";
                    handoff = core.process.invocation "/bin/true" [];
                  })
                ];
              };
          }))
    .outcome
    .machine
    .manifest);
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

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add adapter platform && nix flake check --print-build-logs`
Expected: exit code 1, with `error: attribute 'program_service' missing`.

- [ ] **Step 3: Write the implementation**

Replace the whole content of `adapter/generation/linux/README.md` with:

```markdown
# Linux

The adapter `linux` of the port `generation`. A generation is a directory with its plans and its
records. The plan `activation` runs while the machine starts: it mounts `/run`, lets
`cymenixos activate` link every configuration file, realize the accounts and mark the generation
as the current one, follows every step that runs once and every transition step, and hands off to
the first process of the service manager. The plan `switch` follows the transition steps alone,
after `cymenixos switch` has activated the generation. A contributed step follows the steps
`runtime` and `activation` it needs. The records are `configuration.json`, `accounts.json`,
`manifest.json`, which the platform states as settings, and `boot.json`, the boot entry with the
menu of the bootloader, whose parameters leave out `init`, since a record of a generation cannot
name the generation; `cymenixos boot` adds it. The images of the kernel and of the initramfs are beside them.
```

Replace the whole content of `adapter/generation/linux/default.nix` with:

```nix
{
  core,
  packages,
  plan_file,
  transition_program,
}: let
  inherit (core.module_system) adapter structure type;
  inherit (core) process;
  marker_step = name: predecessors: process.step name (process.invocation "${packages.coreutils}/bin/true" []) {inherit predecessors;};
in
  adapter {
    port = core.generation.ports.generation;
    name = "linux";
    settings = structure.closed "linux generation" {
      accounts = structure.field type.text {default = "[]";};
      manifest = structure.field type.text {default = "[]";};
    };
    implementation = {
      settings,
      dependencies,
      contributions,
      ...
    }: let
      configuration_files = builtins.concatMap (contribution: contribution.configuration_files or []) contributions;
      boot_steps = builtins.concatMap (contribution: contribution.steps or []) contributions;
      transition_steps = builtins.concatMap (contribution: contribution.transition_steps or []) contributions;
      activation = plan_file.executable "activation" {
        steps =
          [
            (process.step "runtime" (process.invocation "${packages.util-linux}/bin/mount" ["-t" "tmpfs" "tmpfs" "/run"]) {})
            (process.step "activation" {
                program = "${transition_program}/bin/cymenixos";
                arguments = [
                  (process.text_argument "activate")
                  (process.kernel_parameter_argument "init")
                ];
              } {
                predecessors = ["runtime"];
              })
          ]
          ++ boot_steps
          ++ transition_steps;
        handoff = process.invocation dependencies.service_manager.init_program [];
        rescue = process.invocation "${packages.busybox}/bin/busybox" ["sh"];
      };
      switch = plan_file.executable "switch" {
        steps =
          [
            (marker_step "runtime" [])
            (marker_step "activation" ["runtime"])
          ]
          ++ transition_steps;
      };
      configuration_record = packages.writeText "configuration.json" (builtins.toJSON (map (configuration_file: {
          inherit (configuration_file) path;
          target = configuration_file.source;
        })
        configuration_files));
      accounts_record = packages.writeText "accounts.json" settings.accounts;
      manifest_record = packages.writeText "manifest.json" settings.manifest;
      boot_entries =
        if dependencies.bootloader == null
        then []
        else [
          {
            name = "boot.json";
            path = packages.writeText "boot.json" (builtins.toJSON {
              kernel = dependencies.kernel.image;
              initramfs = dependencies.initramfs.image;
              inherit (dependencies.kernel) parameters;
              inherit (dependencies.bootloader) menu_path menu_header entry_template boot_directory boot_mount_point;
            });
          }
        ];
      generation = packages.linkFarm "generation" ([
          {
            name = "activation";
            path = activation;
          }
          {
            name = "switch";
            path = switch;
          }
          {
            name = "kernel";
            path = dependencies.kernel.image;
          }
          {
            name = "initramfs";
            path = dependencies.initramfs.image;
          }
          {
            name = "configuration.json";
            path = configuration_record;
          }
          {
            name = "accounts.json";
            path = accounts_record;
          }
          {
            name = "manifest.json";
            path = manifest_record;
          }
        ]
        ++ boot_entries);
      parameters = dependencies.kernel.parameters ++ ["init=${generation}/activation"];
    in {
      interface = {
        path = "${generation}";
        inherit parameters;
        kernel = dependencies.kernel.image;
        initramfs = dependencies.initramfs.image;
      };
    };
  }
```

Replace the whole content of `adapter/service_manager/runit/README.md` with:

```markdown
# Runit

The adapter `runit` of the port `services.service_manager`. Its stages are plans: stage 1 follows
every start step, stage 2 hands off to `runsvdir` over `/run/runit/service`, and stage 3 ends.
Every service is a directory whose `run` is a plan that hands off to the invocation of the
service, and whose `supervise` is a link into `/run/runit`, so the store stays read only. It
contributes the link `/etc/runit` and a managed link below `/run/runit/service` for every service
to the generation, so a switch adds, replaces and removes services and `runsvdir` follows, and a
step for the directory of every supervision on every activation. Its first process is `runit`.
```

Replace the whole content of `adapter/service_manager/runit/default.nix` with:

```nix
{
  core,
  packages,
  plan_file,
  ...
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
      stages = packages.linkFarm "runit-stages" [
        {
          name = "1";
          path = plan_file.executable "1" {steps = start_steps;};
        }
        {
          name = "2";
          path = plan_file.executable "2" {
            handoff = (process.invocation "${packages.runit}/bin/runsvdir" ["-P" "/run/runit/service"]) // {environment.PATH = "${packages.runit}/bin";};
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
          configuration_files =
            [
              {
                path = "/etc/runit";
                source = "${stages}";
              }
            ]
            ++ map (service: {
              path = "/run/runit/service/${service.name}";
              source = "${service_directory service}";
            })
            services;
          transition_steps =
            [(process.step "service_directory" (process.invocation "${packages.coreutils}/bin/mkdir" ["-p" "/run/runit/service"]) {predecessors = ["runtime"];})]
            ++ map (service: process.step "supervision ${service.name}" (process.invocation "${packages.coreutils}/bin/mkdir" ["-p" (supervision_path service.name)]) {predecessors = ["runtime"];}) services;
        })
      ];
    };
  }
```

Replace the whole content of `adapter/identity/linux/README.md` with:

```markdown
# Linux

The adapter `linux` of the port `identity`: the host name of the kernel and `/etc/hostname`.
```

Replace the whole content of `adapter/identity/linux/default.nix` with:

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
          transition_steps = [
            (process.step "host_name" (process.invocation "${packages.busybox}/bin/hostname" [settings.host_name]) {})
          ];
        })
      ];
    };
  }
```

Replace the whole content of `adapter/file_system/ext4/README.md` with:

```markdown
# Ext4

The adapter `ext4` of the port `storage.file_system`. The root is mounted by its label in the
initramfs, once the module `ext4` is loaded, and retried while its device is not yet there; every
other mount point is mounted by the activation.
```

Replace the whole content of `adapter/file_system/ext4/default.nix` with:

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
                predecessors = ["activation"];
                inherit retry;
              })
            ];
          })
        ];
    };
  }
```

Replace the whole content of `adapter/initramfs/cpio/README.md` with:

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

Replace the whole content of `adapter/initramfs/cpio/default.nix` with:

```nix
{
  core,
  packages,
  plan_file,
  ...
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

Create `adapter/program_service/plan_service/README.md`:

```markdown
# Plan service

The adapter `plan_service` of the port `services.program_service`: a service whose program is a
plan of its steps with its handoff and its rescue, so a machine runs a program of its own under
its service manager without a script.
```

Create `adapter/program_service/plan_service/default.nix`:

```nix
{
  core,
  plan_file,
  ...
}: let
  inherit (core.module_system) adapter contribution;
in
  adapter {
    port = core.services.ports.program_service;
    name = "plan_service";
    receivers = [core.services.ports.service_manager];
    implementation = {settings, ...}: {
      contributions = [
        (contribution core.services.ports.service_manager {
          services = [
            {
              inherit (settings) name;
              invocation = {
                program = "${plan_file.executable "service-${settings.name}" {inherit (settings) steps handoff rescue;}}";
              };
            }
          ];
        })
      ];
    };
  }
```

Replace the whole content of `platform/linux/README.md` with:

```markdown
# Linux

The platform Linux: a composition of the adapters below `adapter`, every adapter reached as
`adapters.<port>.<tool>`, and of the domain composed from the packages of concepts. `machine`
assembles the configuration of a machine with the generation of Linux and yields its errors, or
the interfaces of its generation and of its bootloader. It assembles twice: the first assembly
yields the manifest, which the generation of the second states without its own entry, beside the
accounts of the configuration, root with the identifier 0 and every account with its home and
the file of its password. `disk_image` writes the image of a disk
that boots a generation.
```

Replace the whole content of `platform/linux/default.nix` with:

```nix
{
  core,
  packages,
}: let
  plan_program = packages.callPackage ../../nix/flake/packages/plan {};
  transition_program = packages.callPackage ../../nix/flake/packages/transition {};
  plan_file = import ./plan_file {inherit packages plan_program;};
  adapter_arguments = {inherit core packages plan_file transition_program;};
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
    account_extensions = [core.login.extension];
  };
  machine_assembly = import ../../application/machine_assembly {inherit core;};
  port_interface = outcome: port_name: let
    entries = builtins.filter (entry: entry.port_name == port_name) outcome.machine.manifest;
  in
    if entries == []
    then null
    else outcome.machine.interfaces.${(builtins.head entries).digest};
  shell = "${packages.bashInteractive}/bin/bash";
  account_records = configuration:
    [
      {
        name = "root";
        home = "/root";
        inherit shell;
        identifier = 0;
      }
    ]
    ++ map (account_name: {
      name = account_name;
      home = "/home/${account_name}";
      inherit shell;
      password_file = (configuration.accounts.${account_name}.login or {}).password_file or null;
    }) (builtins.attrNames (configuration.accounts or {}));
  generation_selection = configuration: manifest:
    adapters.generation.linux {
      accounts = builtins.toJSON (account_records configuration);
      inherit manifest;
    };
in {
  inherit adapters domain plan_program transition_program;
  machine = configuration: let
    draft = machine_assembly {
      inherit domain;
      configuration = configuration // {generation = generation_selection configuration "[]";};
    };
    manifest = builtins.toJSON (builtins.filter (entry: entry.port_name != core.generation.ports.generation.name) (draft.machine.manifest or []));
    outcome = machine_assembly {
      inherit domain;
      configuration = configuration // {generation = generation_selection configuration manifest;};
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

Replace the whole content of `platform/linux/disk_image/README.md` with:

```markdown
# Disk image

An image of a disk with a file system ext4 of its label and size, which contains the closure of a
generation and of every extra path in `/nix/store`, the generation as the first generation of the
profile `/nix/var/nix/profiles/cymenixos`, its kernel and its initramfs in the boot directory of
its bootloader, the menu of its bootloader with the entry of the generation, and the mount points
of the system. The paths of the menu are relative to the mount point of the bootloader.
```

Replace the whole content of `platform/linux/disk_image/default.nix` with:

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
  extra_paths ? [],
}: let
  generation_name = baseNameOf generation.path;
  boot_directory = "${bootloader.boot_directory}/${generation_name}";
  mount_point = lib.removeSuffix "/" bootloader.boot_mount_point;
  menu_path = system_path: let
    relative_path = lib.removePrefix mount_point system_path;
  in
    if lib.hasPrefix "/" relative_path
    then relative_path
    else "/${relative_path}";
  entry = lib.replaceStrings ["@title@" "@kernel@" "@initramfs@" "@parameters@"] ["cymenixos 1" (menu_path "${boot_directory}/kernel") (menu_path "${boot_directory}/initramfs") (builtins.concatStringsSep " " generation.parameters)] bootloader.entry_template;
  menu = bootloader.menu_header + entry;
  closure = closureInfo {rootPaths = [generation.path] ++ extra_paths;};
in
  stdenvNoCC.mkDerivation {
    name = "disk.raw";
    dontUnpack = true;
    nativeBuildInputs = [e2fsprogs];
    inherit menu;
    passAsFile = ["menu"];
    buildPhase = ''
      root="$PWD/root"
      profile="$root/nix/var/nix/profiles/cymenixos"
      mkdir -p "$root/nix/store" "$root${boot_directory}" "$root$(dirname ${bootloader.menu_path})" "$profile" "$root/proc" "$root/sys" "$root/dev" "$root/run" "$root/tmp" "$root/etc" "$root/var"
      while read -r store_path; do
        cp -a "$store_path" "$root/nix/store/"
      done < ${closure}/store-paths
      cp ${generation.kernel} "$root${boot_directory}/kernel"
      cp ${generation.initramfs} "$root${boot_directory}/initramfs"
      cp "$menuPath" "$root${bootloader.menu_path}"
      ln -s ${generation.path} "$profile/machine-1-link"
      ln -s machine-1-link "$profile/machine"
      mke2fs -q -t ext4 -d "$root" -L ${label} disk.raw ${size}
    '';
    installPhase = ''
      cp disk.raw "$out"
    '';
  }
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet adapter platform && alejandra --check adapter platform`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add adapter platform && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 85 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add adapter platform
git commit --message "feat(platform): generations with their records, services as managed links, and accounts"
```

### Task 4: The gate transition

**Files:**
- Create: `nix/flake/checks/transition/{default.nix,README.md}`
- Modify: `nix/flake/checks/default.nix` (replace it whole)

**Interfaces:**
- Consumes: the platform of Task 3.
- Produces: `checks.x86_64-linux.transition`, which boots a machine whose program service switches it with `cymenixos switch` to a second generation; the program service of the second generation reports, leaves a marker and rolls the machine back with `cymenixos roll-back`; a program service of the first generation reports the rollback once the marker is there. The gate passes once the serial console shows both reports within 240 seconds.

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
  transition = callPackage ./transition {inherit core packages platform;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add nix && nix flake check --print-build-logs`
Expected: exit code 1, with `error: Path 'nix/flake/checks/transition' does not exist in Git repository "...".`.

- [ ] **Step 3: Write the implementation**

Create `nix/flake/checks/transition/README.md`:

```markdown
# Transition

Boots a machine of the platform Linux in QEMU whose program service switches it with
`cymenixos switch` to a second generation, whose own program service reports, leaves a marker and
rolls the machine back with `cymenixos roll-back`; the first generation then reports the rollback.
It fails unless the serial console shows the switch to generation 2 and the rollback to
generation 1 within 240 seconds.
```

Create `nix/flake/checks/transition/default.nix`:

```nix
{
  core,
  grub2,
  mtools,
  packages,
  platform,
  qemu_kvm,
  stdenvNoCC,
  writeText,
  xorriso,
}: let
  inherit (platform) adapters transition_program;
  inherit (core) process;
  echo = text: process.invocation "${packages.busybox}/bin/busybox" ["echo" text];
  rest = process.invocation "${packages.busybox}/bin/busybox" ["sleep" "2147483647"];
  marker_path = "/var/lib/cymenixos-gate/rollback";
  configuration = program_services: {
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
      inherit program_services;
    };
    storage.root = adapters.file_system.ext4 {
      mount_point = "/";
      label = "root";
    };
    identity = adapters.identity.linux {host_name = "cymenixos";};
  };
  second = platform.machine (configuration [
    (adapters.program_service.plan_service {
      name = "transition_probe";
      steps = [
        (process.step "report" (echo "[TRANSITION] the transition reached generation 2") {})
        (process.step "marker_directory" (process.invocation "${packages.coreutils}/bin/mkdir" ["-p" (dirOf marker_path)]) {})
        (process.step "marker" (process.invocation "${packages.coreutils}/bin/touch" [marker_path]) {predecessors = ["marker_directory" "report"];})
        (process.step "rollback" (process.invocation "${transition_program}/bin/cymenixos" ["roll-back"]) {predecessors = ["marker"];})
      ];
      handoff = rest;
    })
  ]);
  first = platform.machine (configuration [
    (adapters.program_service.plan_service {
      name = "transition_probe";
      steps = [
        (process.step "first_pass" (process.invocation "${packages.coreutils}/bin/test" ["!" "-e" marker_path]) {})
        (process.step "switch" (process.invocation "${transition_program}/bin/cymenixos" ["switch" second.generation.path]) {predecessors = ["first_pass"];})
      ];
      handoff = rest;
      rescue = rest;
    })
    (adapters.program_service.plan_service {
      name = "rollback_witness";
      steps = [
        (process.step "marker" (process.invocation "${packages.coreutils}/bin/test" ["-e" marker_path]) {
          retry = {
            interval_milliseconds = 500;
            time_bound_milliseconds = 300000;
          };
        })
        (process.step "report" (echo "[TRANSITION] the rollback reached generation 1") {predecessors = ["marker"];})
      ];
      handoff = rest;
    })
  ]);
  machine_errors = first.errors ++ second.errors;
  disk = platform.disk_image {
    inherit (first) generation bootloader;
    label = "root";
    size = "3G";
    extra_paths = [second.generation.path];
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
  if machine_errors != []
  then throw (builtins.concatStringsSep "\n" (map core.error.description machine_errors))
  else
    stdenvNoCC.mkDerivation {
      name = "transition";
      dontUnpack = true;
      nativeBuildInputs = [qemu_kvm];
      requiredSystemFeatures = ["kvm"];
      buildPhase = ''
        cp ${disk} disk.raw
        chmod u+w disk.raw
        touch serial.log
        qemu-system-x86_64 -machine accel=kvm:tcg -m 1024 -display none -no-reboot -serial file:serial.log -drive file=disk.raw,if=virtio,format=raw -cdrom ${payload} -boot d &
        qemu=$!
        rollback_presence=absence
        for second in $(seq 240); do
          if grep --quiet "the rollback reached generation 1" serial.log; then
            rollback_presence=presence
            break
          fi
          sleep 1
        done
        if kill "$qemu"; then
          wait "$qemu" || echo "[TRANSITION] QEMU ended on its signal."
        fi
        grep "TRANSITION\|cymenixos:" serial.log || echo "[TRANSITION] the console shows no line of the transition."
        if [ "$rollback_presence" = absence ]; then
          tail --lines 60 serial.log
          echo "[TRANSITION] the machine showed no rollback within 240 seconds."
          exit 1
        fi
        if ! grep --quiet "the transition reached generation 2" serial.log; then
          echo "[TRANSITION] the machine rolled back without reaching generation 2."
          exit 1
        fi
        echo "[TRANSITION] the machine switched to generation 2 and rolled back to generation 1."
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
Expected: exit code 0, and `evaluation> [EVALUATION] 85 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add nix
git commit --message "feat(checks): switch a machine to a second generation and roll it back in QEMU"
```

### Task 5: The gate transition in the list of gates

**Files:**
- Modify: `docs/GATES.md`

**Interfaces:**
- Consumes: the code of the earlier tasks.
- Produces: a document whose examples are the forms the code accepts.

- [ ] **Step 1: Replace a passage**

In `docs/GATES.md`, replace this text:

```markdown
| `rustfmt` | a file of Rust that rustfmt would change |
```

with this text:

```markdown
| `rustfmt` | a file of Rust that rustfmt would change |
| `transition` | a machine of the platform Linux in QEMU that does not switch to a second generation with `cymenixos switch` and back with `cymenixos roll-back` within 240 seconds |
```

- [ ] **Step 2: Run the gate**

Run: `git add docs/GATES.md && nix flake check --print-build-logs`
Expected: exit code 0; the gate `word` reads the changed document too.

- [ ] **Step 3: Commit**

```bash
git add docs/GATES.md
git commit --message "docs: list the gate transition"
```

### Task 6: The accounts in the open question

**Files:**
- Modify: `docs/ROADMAP.md`

**Interfaces:**
- Consumes: the code of the earlier tasks.
- Produces: a document whose examples are the forms the code accepts.

- [ ] **Step 1: Replace a passage**

In `docs/ROADMAP.md`, replace this text:

```markdown
The accounts of M3 join M4 with the account database, since a
  login prompt needs no account.
```

with this text:

```markdown
The accounts of M3 joined M4 with the account database, since a
  login prompt needs no account.
```

- [ ] **Step 2: Run the gate**

Run: `git add docs/ROADMAP.md && nix flake check --print-build-logs`
Expected: exit code 0; the gate `word` reads the changed document too.

- [ ] **Step 3: Commit**

```bash
git add docs/ROADMAP.md
git commit --message "docs: state that the accounts of M3 joined M4"
```

## After this plan

M5 follows in a plan of its own: the base of a desktop, with seatd, turnstile, elogind, dbus, polkit, pipewire, a greeter and Hyprland, and the groups and rules of polkit that translate the grants of the accounts.
