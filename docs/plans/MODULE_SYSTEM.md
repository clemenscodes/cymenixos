# The module system: plan for M0 and M1

> **For agentic workers:** REQUIRED SUB-SKILL: Use subagent-driven-development (recommended) or executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Set up the rules and gates of Sous in CymenixOS (M0), then build the module system of ports and adapters and its use case `assembly` in plain Nix (M1), as `docs/ROADMAP.md` and `docs/ARCHITECTURE.md` state.

**Architecture:** The module system is a set of concepts below `core/module_system`, each a directory with its `default.nix`, its `README.md` and its cases in `tests/default.nix`, and `core/module_system/default.nix` gathers them into one value. Every check returns its errors as values and never throws. Every walk over a value goes through `builtins.genericClosure`, so no function recurses. The use case `assembly` below `application/assembly` checks a configuration, gathers its selections into nodes by their digest, orders them, runs their implementations and yields interfaces, contributions and a manifest. The gates are derivations below `nix/flake/checks`, and the flake exposes them as `checks.x86_64-linux`.

**Tech Stack:** Nix 2.34 with `builtins` alone in `core` and `application`; nixpkgs for the gates: `stdenvNoCC`, `alejandra` 4.1, `statix`, `deadnix`, `gawk`, `findutils`, `gnugrep` and `lib.fileset`.

## Global Constraints

- The documents of Task 1, `CLAUDE.md`, `docs/STYLE.md` and `docs/GATES.md`, bind every later task. They state the rules of Sous in full, and no step reads a file of Sous or assumes a path of it: Sous need not be on the machine.
- Every identifier contains a noun and is written in snake case, none is shortened, and none contains a word `docs/STYLE.md` refuses in names, such as `of`, `at`, `one`, `given` or `build`.
- No file of `core`, `application`, `docs` and `nix` contains a word of `nix/flake/checks/word/refused_forms.txt`, and no text contains an em dash.
- The code below `core` and `application` reaches `builtins` alone: no `pkgs`, `packages`, `nixpkgs` or `lib`.
- No Nix file contains a comment, and every directory with a `default.nix` has a `README.md` beside it.
- A flake sees tracked files alone: `git add` every new file before a gate runs.
- The gate is every check whose derivation the change alters, built side by side, and `evaluation`, as `docs/GATES.md` states, and only exit code 0 counts.
- Nothing in `modules`, `overlays` or `flake.nix` changes, except the output `checks` that Task 2 adds to `flake.nix`.
- A commit message has the form `type(scope): text`, as the history of the repository does, and names no assistant as its author or coauthor; a hook on the machine refuses such a line. Nothing is pushed.

## The files

| File | What it is |
|---|---|
| `CLAUDE.md` | the rules for every agent, rewritten for the two trees |
| `docs/STYLE.md` | how the rules of Sous apply to the new tree |
| `docs/GATES.md` | every gate and what it refuses |
| `flake.nix` | gains the output `checks.x86_64-linux` and nothing else |
| `nix/flake/checks/default.nix` | the source of the gates, the cases of the gate `evaluation`, and every gate |
| `nix/flake/checks/<gate>/default.nix` | `comment`, `core`, `deadnix`, `evaluation`, `format`, `readme`, `statix`, `word` |
| `nix/flake/checks/word/refused_forms.txt` | the list of refused words, part of the repository already |
| `core/module_system/default.nix` | gathers the concepts into the value `module_system` |
| `core/module_system/error` | every error as a value, and its description |
| `core/module_system/cost` | the costs of a change and their maximum |
| `core/module_system/type` | the types, the walk over a value and the check |
| `core/module_system/structure` | closed and open structures, fields and extensions |
| `core/module_system/port` | the record of a concept |
| `core/module_system/adapter` | the implementation of a port, and its selection |
| `core/module_system/contribution` | a value for the port that receives it |
| `core/module_system/record` | the canonical text of a value and its digest |
| `core/module_system/filling` | a value with every default stated |
| `application/assembly` | the use case `assembly`, its fixture and its cases |

---

### Task 1: The rules of the new tree

**Files:**
- Modify: `CLAUDE.md` (replace it whole)
- Create: `docs/STYLE.md`
- Create: `docs/GATES.md`

**Interfaces:**
- Consumes: `docs/ROADMAP.md` and `docs/ARCHITECTURE.md` as they are.
- Produces: the binding rules every later task follows.

- [ ] **Step 1: Read the decisions and the architecture**

Read `docs/ROADMAP.md` and `docs/ARCHITECTURE.md` in full. The list of refused words, `nix/flake/checks/word/refused_forms.txt`, is part of the repository already.

- [ ] **Step 2: Rewrite `CLAUDE.md`**

Replace the whole content of `CLAUDE.md` with:

```markdown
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
| the new tree: `core`, `application`, `nix`, `docs`, and later `adapter`, `platform` and `crates` | the module system and its domain, as `docs/ROADMAP.md` and `docs/ARCHITECTURE.md` state |
| the old tree: `modules`, `overlays` and the output `nixosModules` | the modules of NixOS that amaru, nexo, oro and nani use until each of them moves |

The old tree is exempt from the rules below until it goes. A fix there follows its own style.

## Permanent rules for every agent

- **Only the documents directly in `docs` bind**, never a file in one of its subdirectories. Read
  this file, every file directly in `docs`, and the `README.md` beside every module you touch,
  before you touch a single file. A plan under `docs/plans` is a working note: it decides nothing.
- **The rules of Sous bind the new tree, and `docs/STYLE.md` states them in full.** No document,
  gate or program of this repository reads a file of Sous or assumes a path of it: Sous need not
  be on the machine, and everything works the same without it.
- **The gates whose derivation the change alters, and `evaluation`, are the gate.** Only their exit
  codes say whether the tree is green. `docs/GATES.md` lists every gate. A new file reaches the gate only once `git add` has
  staged it, because a flake sees tracked files alone.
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
```

- [ ] **Step 3: Write `docs/STYLE.md` and `docs/GATES.md`**

Create `docs/STYLE.md`:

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

The rules for Rust join this page with the first crate, before its first line is written.
```

Create `docs/GATES.md`:

```markdown
# The gates

Every gate whose derivation a change alters runs, side by side, and `evaluation`, and only their exit
codes say whether the tree is green. A single gate runs as `nix build --no-link --print-build-logs
.#checks.x86_64-linux.<gate>`. Every gate reads `application`, `core`, `docs` and `nix`, and the
old tree is exempt until it goes.

| Gate | What it refuses |
|---|---|
| `comment` | a comment in a Nix file or a shell script |
| `core` | a Nix file below `core` that names `pkgs`, `packages`, `nixpkgs` or `lib` |
| `deadnix` | a binding or an argument that no code reads |
| `evaluation` | a case whose outcome differs from its expectation |
| `format` | a Nix file that alejandra would change |
| `readme` | a directory with a `default.nix` and no `README.md` |
| `statix` | an antipattern statix finds in a Nix file |
| `word` | a word that is wrong in every technical text, in any file |
```

- [ ] **Step 4: Scan the three documents**

Run: `grep --line-number --ignore-case --word-regexp --file=<(tr ' ' '\n' < nix/flake/checks/word/refused_forms.txt) CLAUDE.md docs/STYLE.md docs/GATES.md; grep --perl-regexp --line-number '\x{2014}' CLAUDE.md docs/STYLE.md docs/GATES.md`
Expected: no output.

- [ ] **Step 5: Commit**

```bash
git add CLAUDE.md docs/STYLE.md docs/GATES.md
git commit --message "docs: bind the new tree to the rules of Sous"
```

### Task 2: The static gates

**Files:**
- Create: `nix/flake/checks/README.md`, `nix/flake/checks/default.nix`
- Create: `nix/flake/checks/<gate>/default.nix` and `nix/flake/checks/<gate>/README.md` for `comment`, `deadnix`, `format`, `readme`, `statix` and `word`
- Modify: `flake.nix`, the attribute set of `outputs`, before `nixosModules`

**Interfaces:**
- Consumes: nothing of earlier tasks.
- Produces: `checks.x86_64-linux.{comment,deadnix,format,readme,statix,word}`, each a derivation whose build fails on a finding; and the binding `source` in `nix/flake/checks/default.nix`, the files of `application`, `core`, `docs` and `nix`, each through `lib.fileset.maybeMissing`, so a missing directory is no error.

- [ ] **Step 1: Write the gates**

Create `nix/flake/checks/README.md`:

```markdown
# Checks

The gates of the new tree. Every gate reads `core`, `application`, `docs` and `nix`, and the tree
`modules` is exempt until it goes. `docs/GATES.md` lists what each gate refuses.
```

Create `nix/flake/checks/comment/README.md`:

```markdown
# Comment

Refuses every comment in a Nix file or a shell script. What a module is for is in the
`README.md` beside it.
```

Create `nix/flake/checks/comment/default.nix`:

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
  '';
  installPhase = ''
    touch "$out"
  '';
}
```

Create `nix/flake/checks/deadnix/README.md`:

```markdown
# Deadnix

Refuses every binding and argument that no code reads.
```

Create `nix/flake/checks/deadnix/default.nix`:

```nix
{
  deadnix,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "deadnix";
  src = source;
  nativeBuildInputs = [deadnix];
  buildPhase = ''
    deadnix --fail .
  '';
  installPhase = ''
    touch "$out"
  '';
}
```

Create `nix/flake/checks/format/README.md`:

```markdown
# Format

Refuses every Nix file that alejandra would change.
```

Create `nix/flake/checks/format/default.nix`:

```nix
{
  alejandra,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "format";
  src = source;
  nativeBuildInputs = [alejandra];
  buildPhase = ''
    alejandra --check .
  '';
  installPhase = ''
    touch "$out"
  '';
}
```

Create `nix/flake/checks/readme/README.md`:

```markdown
# Readme

Refuses every directory with a `default.nix` and no `README.md` beside it.
```

Create `nix/flake/checks/readme/default.nix`:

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
    find . -type f -name default.nix -print0 | sort --zero-terminated > "$NIX_BUILD_TOP/modules"
    absence_count=0
    while IFS= read -r -d "" module; do
      directory=$(dirname "$module")
      if [ ! -f "$directory/README.md" ]; then
        echo "[README] $directory has a default.nix and no README.md beside it."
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

Create `nix/flake/checks/statix/README.md`:

```markdown
# Statix

Refuses every Nix file in which statix finds an antipattern.
```

Create `nix/flake/checks/statix/default.nix`:

```nix
{
  source,
  statix,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "statix";
  src = source;
  nativeBuildInputs = [statix];
  buildPhase = ''
    statix check .
  '';
  installPhase = ''
    touch "$out"
  '';
}
```

Create `nix/flake/checks/word/README.md`:

```markdown
# Word

Refuses every word that is wrong in every technical text, in every file of the tree.
`refused_forms.txt` lists every form of them, the same forms Sous refuses, and it is the one file
of this repository that spells them.
```

Create `nix/flake/checks/word/default.nix`:

```nix
{
  findutils,
  gawk,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "word";
  src = source;
  nativeBuildInputs = [
    findutils
    gawk
  ];
  buildPhase = ''
    refused_forms=nix/flake/checks/word/refused_forms.txt
    find . -type f -not -path "./$refused_forms" -print0 | sort --zero-terminated > "$NIX_BUILD_TOP/text_files"
    if ! LC_ALL=C xargs --null awk -v refused_forms="$refused_forms" '
      BEGIN {
        while ((getline form_line < refused_forms) > 0) {
          form_count = split(form_line, form_list, " ")
          for (position = 1; position <= form_count; position += 1) {
            refusal[form_list[position]] = 1
            refusal_count += 1
          }
        }
        if (refusal_count == 0) {
          printf "[WORD] the list of refused words `%s` is missing or empty.\n", refused_forms
          exit 1
        }
      }
      {
        text = gensub(/([a-z0-9])([A-Z])/, "\\1 \\2", "g", $0)
        text = gensub(/([A-Z]+)([A-Z][a-z])/, "\\1 \\2", "g", text)
        word_count = split(tolower(text), word_list, /[^a-z]+/)
        for (position = 1; position <= word_count; position += 1) {
          if (word_list[position] in refusal) {
            printf "[WORD] %s:%d: `%s` is wrong in every technical text. State what the thing is and what it does.\n", FILENAME, FNR, word_list[position]
            finding_count += 1
          }
        }
      }
      END {
        if (finding_count > 0) {
          exit 1
        }
      }
    ' < "$NIX_BUILD_TOP/text_files"; then
      echo "[WORD] a file contains a word that is wrong in every technical text, as $refused_forms lists it."
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
```

`nix/flake/checks/word/refused_forms.txt` is part of the repository already and stays as it is: six lines, every form of a word on a line. This plan spells none of them, because the gate `word` reads the plan too.

Create `nix/flake/checks/default.nix`:

```nix
{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
in {
  comment = callPackage ./comment {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Expose the gates in `flake.nix`**

In `flake.nix`, insert this attribute into the attribute set that `outputs` yields, directly before `nixosModules = {`:

```nix
    checks = {
      ${system} = import ./nix/flake/checks {
        inherit (pkgs) callPackage lib;
      };
    };

```

The aggregator is imported and not called through `callPackage`, because `callPackage` adds `override` to its result, and `nix flake check` refuses an attribute of `checks` that is no derivation.

- [ ] **Step 3: Format and stage**

Run: `alejandra --quiet nix && alejandra --check nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add nix flake.nix`

- [ ] **Step 4: Run the gate**

Run: `nix flake check --print-build-logs`
Expected: exit code 0, with `checking derivation checks.x86_64-linux.<gate>...` for the six gates.

- [ ] **Step 5: Show that the gates refuse**

Run: `refused_word=$(head --lines 1 nix/flake/checks/word/refused_forms.txt | cut --delimiter ' ' --fields 1) && mkdir --parents nix/violation && printf '# a comment\n{}: "%s"\n' "$refused_word" > nix/violation/default.nix && git add nix/violation && nix build --no-link --print-build-logs --keep-going .#checks.x86_64-linux.comment .#checks.x86_64-linux.word .#checks.x86_64-linux.readme; git rm --cached --quiet -r nix/violation && rm --recursive nix/violation`
Expected: all three builds fail, with `[COMMENT] ./nix/violation/default.nix:1: # a comment`, with `[WORD] ./nix/violation/default.nix:2:` followed by the first word of the list and `is wrong in every technical text.`, and with `[README] ./nix/violation has a default.nix and no README.md beside it.` Afterwards `git status --short` lists no file below `nix/violation`.

- [ ] **Step 6: Commit**

```bash
git add nix flake.nix
git commit --message "feat(checks): gate the new tree for format, lints, comments, words and readmes"
```

### Task 3: Errors, costs and the gates evaluation and core

**Files:**
- Create: `core/module_system/README.md`, `core/module_system/default.nix`
- Create: `core/module_system/error/{default.nix,README.md}`, `core/module_system/error/tests/{default.nix,README.md}`
- Create: `core/module_system/cost/{default.nix,README.md}`, `core/module_system/cost/tests/{default.nix,README.md}`
- Create: `nix/flake/checks/evaluation/{default.nix,README.md}`, `nix/flake/checks/core/{default.nix,README.md}`
- Modify: `nix/flake/checks/default.nix` (replace it whole)

**Interfaces:**
- Consumes: `source` and the gates of Task 2.
- Produces:
  - `module_system.error`: one constructor for every variant, each taking an attribute set and yielding it with `variant`: `type_mismatch { path, expectation, finding }`, `unknown_field { path, structure_name }`, `missing_field { path, structure_name }`, `field_collision { structure_name, field_name }`, `structure_closure { structure_name, field_name }`, `default_absence { structure_name, field_name }`, `port_mismatch { path, expectation, finding }`, `dependency_shape { port_name, adapter_name, dependency_name }`, `dependency_absence { path, dependency_name, port_name }`, `dependency_excess { path, dependency_name, port_name, count }`, `receiver_absence { path, port_name }`, `reception_absence { path, port_name }`, `cycle { paths }`; and `description error`, the text of an error. A path is a list of field names, map keys and list indices.
  - `module_system.cost`: `activation`, `reboot`, `migration`, `installation`, each `{ variant = "cost"; name; rank; }` with the ranks 1 to 4, and `maximum costs`, the cost of the highest rank, `activation` for an empty list.
  - `checks.x86_64-linux.evaluation`: fails with every case whose `outcome` differs from its `expectation`. A tests file is `{module_system}: [ { name; outcome; expectation; } ... ]`, and `nix/flake/checks/default.nix` lists every directory whose `tests` it imports.
  - `checks.x86_64-linux.core`: fails on `pkgs`, `packages`, `nixpkgs` or `lib` in a Nix file below `core`, and when `core` has no Nix file.

- [ ] **Step 1: Write the cases first**

Create `core/module_system/error/tests/README.md`:

```markdown
# The cases of the concept error

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/module_system/error/tests/default.nix`:

```nix
{module_system}: let
  inherit (module_system) error;
in [
  {
    name = "a type mismatch describes its path with the index of a list";
    outcome = error.description (error.type_mismatch {
      path = ["text_editors" 2 "theme"];
      expectation = "a text";
      finding = "an integer";
    });
    expectation = "text_editors[2].theme: expected a text, found an integer";
  }
  {
    name = "an error at the root describes the configuration";
    outcome = error.description (error.type_mismatch {
      path = [];
      expectation = "a structure machine";
      finding = "a list";
    });
    expectation = "the configuration: expected a structure machine, found a list";
  }
  {
    name = "a cycle describes its paths in their order";
    outcome = error.description (error.cycle {paths = [["alpha"] ["beta"]];});
    expectation = "the adapters at alpha -> beta depend on each other in a cycle";
  }
]
```

Create `core/module_system/cost/tests/README.md`:

```markdown
# The cases of the concept cost

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/module_system/cost/tests/default.nix`:

```nix
{module_system}: let
  inherit (module_system) cost;
in [
  {
    name = "the maximum of several costs is the highest";
    outcome = (cost.maximum [cost.reboot cost.migration cost.activation]).name;
    expectation = "migration";
  }
  {
    name = "the maximum of no cost is the activation";
    outcome = (cost.maximum []).name;
    expectation = "activation";
  }
  {
    name = "the installation ranks above the migration";
    outcome = cost.installation.rank > cost.migration.rank;
    expectation = true;
  }
]
```

- [ ] **Step 2: Write the gates `evaluation` and `core` and list the cases**

Create `nix/flake/checks/evaluation/README.md`:

```markdown
# Evaluation

Runs every case of the module system and of the application, and fails with the name, the
outcome and the expectation of every case that differs.
```

Create `nix/flake/checks/evaluation/default.nix`:

```nix
{
  cases,
  stdenvNoCC,
}: let
  deviations = builtins.filter (case: case.outcome != case.expectation) cases;
  report = builtins.concatStringsSep "" (map (deviation: "[EVALUATION] ${deviation.name}\n  outcome:     ${builtins.toJSON deviation.outcome}\n  expectation: ${builtins.toJSON deviation.expectation}\n") deviations);
in
  stdenvNoCC.mkDerivation {
    name = "evaluation";
    dontUnpack = true;
    inherit report;
    passAsFile = ["report"];
    buildPhase =
      if deviations == []
      then ''
        echo "[EVALUATION] ${toString (builtins.length cases)} cases agree with their expectation."
      ''
      else ''
        cat "$reportPath"
        echo "[EVALUATION] ${toString (builtins.length deviations)} of ${toString (builtins.length cases)} cases differ from their expectation."
        exit 1
      '';
    installPhase = ''
      touch "$out"
    '';
  }
```

Create `nix/flake/checks/core/README.md`:

```markdown
# Core

Refuses every Nix file below `core` that names `pkgs`, `packages`, `nixpkgs` or `lib`, because
the core reaches the module system and `builtins` alone.
```

Create `nix/flake/checks/core/default.nix`:

```nix
{
  findutils,
  gnugrep,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "core";
  src = source;
  nativeBuildInputs = [
    findutils
    gnugrep
  ];
  buildPhase = ''
    if [ ! -d core ]; then
      echo "[CORE] the tree has no directory core, so the source filter is wrong."
      exit 1
    fi
    find core -type f -name '*.nix' -print0 | sort --zero-terminated > "$NIX_BUILD_TOP/modules"
    if [ ! -s "$NIX_BUILD_TOP/modules" ]; then
      echo "[CORE] core contains no Nix file, so the source filter is wrong."
      exit 1
    fi
    if xargs --null grep --line-number --word-regexp --extended-regexp 'pkgs|packages|nixpkgs|lib' < "$NIX_BUILD_TOP/modules"; then
      echo "[CORE] the lines above name a package set or a library of nixpkgs, and the core receives the module system alone."
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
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
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  module_system = import ../../../core/module_system;
  cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {inherit cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 3: Run the gate and see it fail**

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 1; the evaluation reports `error: path '.../core/module_system/default.nix' does not exist`, because no concept is written yet.

- [ ] **Step 4: Write the concepts**

Create `core/module_system/README.md`:

```markdown
# The module system

The module system knows no machine. It is the port, the adapter, the structure, the field, the
types of locations, the contribution, the cost, the record of a value and its filling with defaults,
as `docs/ARCHITECTURE.md` states. Every concept is a directory of its own, and `default.nix`
gathers them into one value. Its code reaches `builtins` alone.
```

Create `core/module_system/error/README.md`:

```markdown
# Error

Every error of the module system is a value: an attribute set whose `variant` names its kind,
with the data of that kind, such as its `path` in the configuration. A check returns its errors
as a list and never throws. `description` turns an error into the text a person reads.
```

Create `core/module_system/error/default.nix`:

```nix
let
  path_text = path:
    if path == []
    then "the configuration"
    else
      builtins.foldl' (
        text: element:
          if builtins.isInt element
          then "${text}[${toString element}]"
          else if text == ""
          then element
          else "${text}.${element}"
      ) ""
      path;
  descriptions = {
    type_mismatch = error: "${path_text error.path}: expected ${error.expectation}, found ${error.finding}";
    unknown_field = error: "${path_text error.path}: the structure ${error.structure_name} has no such field";
    missing_field = error: "${path_text error.path}: the field is missing, and the structure ${error.structure_name} states no default for it";
    field_collision = error: "the structure ${error.structure_name} receives the field ${error.field_name} twice";
    structure_closure = error: "the structure ${error.structure_name} is closed, so no extension adds the field ${error.field_name}";
    default_absence = error: "the extension of the structure ${error.structure_name} adds the field ${error.field_name} without a default";
    port_mismatch = error: "${path_text error.path}: expected an adapter of the port ${error.expectation}, found an adapter of the port ${error.finding}";
    dependency_shape = error: "the dependency ${error.dependency_name} of the adapter ${error.adapter_name} of the port ${error.port_name} is no location of adapters";
    dependency_absence = error: "${path_text error.path}: the dependency ${error.dependency_name} needs an adapter of the port ${error.port_name}, and the configuration selects none";
    dependency_excess = error: "${path_text error.path}: the dependency ${error.dependency_name} takes no more than a single adapter of the port ${error.port_name}, and the configuration selects ${toString error.count}";
    receiver_absence = error: "${path_text error.path}: the adapter contributes to the port ${error.port_name}, which is not among its receivers";
    reception_absence = error: "${path_text error.path}: the port ${error.port_name} receives no contributions";
    cycle = error: "the adapters at ${builtins.concatStringsSep " -> " (map path_text error.paths)} depend on each other in a cycle";
  };
in {
  type_mismatch = {
    path,
    expectation,
    finding,
  }: {
    variant = "type_mismatch";
    inherit path expectation finding;
  };
  unknown_field = {
    path,
    structure_name,
  }: {
    variant = "unknown_field";
    inherit path structure_name;
  };
  missing_field = {
    path,
    structure_name,
  }: {
    variant = "missing_field";
    inherit path structure_name;
  };
  field_collision = {
    structure_name,
    field_name,
  }: {
    variant = "field_collision";
    inherit structure_name field_name;
  };
  structure_closure = {
    structure_name,
    field_name,
  }: {
    variant = "structure_closure";
    inherit structure_name field_name;
  };
  default_absence = {
    structure_name,
    field_name,
  }: {
    variant = "default_absence";
    inherit structure_name field_name;
  };
  port_mismatch = {
    path,
    expectation,
    finding,
  }: {
    variant = "port_mismatch";
    inherit path expectation finding;
  };
  dependency_shape = {
    port_name,
    adapter_name,
    dependency_name,
  }: {
    variant = "dependency_shape";
    inherit port_name adapter_name dependency_name;
  };
  dependency_absence = {
    path,
    dependency_name,
    port_name,
  }: {
    variant = "dependency_absence";
    inherit path dependency_name port_name;
  };
  dependency_excess = {
    path,
    dependency_name,
    port_name,
    count,
  }: {
    variant = "dependency_excess";
    inherit path dependency_name port_name count;
  };
  receiver_absence = {
    path,
    port_name,
  }: {
    variant = "receiver_absence";
    inherit path port_name;
  };
  reception_absence = {
    path,
    port_name,
  }: {
    variant = "reception_absence";
    inherit path port_name;
  };
  cycle = {paths}: {
    variant = "cycle";
    inherit paths;
  };
  description = error: descriptions.${error.variant} error;
}
```

Create `core/module_system/cost/README.md`:

```markdown
# Cost

The cost of a change, in the order of its rank: `activation`, `reboot`, `migration` and
`installation`. `maximum` yields the highest cost of a list, and the activation for an empty one.
```

Create `core/module_system/cost/default.nix`:

```nix
let
  ranks = {
    activation = 1;
    reboot = 2;
    migration = 3;
    installation = 4;
  };
  cost_value = name: {
    variant = "cost";
    inherit name;
    rank = ranks.${name};
  };
  activation = cost_value "activation";
in {
  inherit activation;
  reboot = cost_value "reboot";
  migration = cost_value "migration";
  installation = cost_value "installation";
  maximum = builtins.foldl' (highest: candidate:
    if candidate.rank > highest.rank
    then candidate
    else highest)
  activation;
}
```

Create `core/module_system/default.nix`:

```nix
let
  error = import ./error;
  cost = import ./cost;
in {
  inherit error cost;
}
```

- [ ] **Step 5: Format, stage and run the gate**

Run: `alejandra --quiet core nix && alejandra --check core nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 6 cases agree with their expectation.`

- [ ] **Step 6: Commit**

```bash
git add core nix
git commit --message "feat(module_system): errors as values and the costs of a change, with the gates evaluation and core"
```

### Task 4: Types and structures

**Files:**
- Create: `core/module_system/type/{default.nix,README.md}`, `core/module_system/type/tests/{default.nix,README.md}`
- Create: `core/module_system/structure/{default.nix,README.md}`, `core/module_system/structure/tests/{default.nix,README.md}`
- Modify: `core/module_system/default.nix`, `nix/flake/checks/default.nix` (replace each whole)

**Interfaces:**
- Consumes: `module_system.error`, `module_system.cost`.
- Produces:
  - `module_system.type`: the types `text`, `integer`, `boolean`, `derivation`, each `{ variant = <name>; }`; the constructors `list element`, `map element`, `option element`, each `{ variant; element; }`, `enumeration names`, `{ variant = "enumeration"; names; }`, and `adapter port`, `{ variant = "adapter"; port; }`; `errors { type, value, path ? [] }`, the list of every error of the value; `items { type, value, path ? [] }`, every item `{ key, path, depth, type, value }` the walk reaches, the first being the root; `children item`, the items directly below a conforming item; `composition compositions arguments`, the result a walk composes from the results of the children, where `compositions` maps every variant of a type to a function of the item and the list of the results of its children; `expectation type` and `finding value`, the texts of a type mismatch; `selection_presence value`, whether a value is a selection.
  - `module_system.structure`: `closed name fields` and `open name fields`, each `{ variant = "structure"; name; openness; fields; declaration_errors = []; }`; `field type declaration`, `{ type; cost; }` plus `default` where the declaration states one, its `cost` being `cost.activation` where it states none; `extension structure fields`, the structure with the added fields, whose `declaration_errors` gain a `structure_closure` for a closed structure, a `field_collision` for a name it has already, and a `default_absence` for a field without a default.
  - A value never contains a field its structure lacks, whether the structure is open or closed.

- [ ] **Step 1: Write the cases first**

The cases of the locations of adapters follow in Task 5, once ports and adapters exist.

Create `core/module_system/type/tests/README.md`:

```markdown
# The cases of the concept type

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/module_system/type/tests/default.nix`:

```nix
{module_system}: let
  inherit (module_system) structure type;
  disk = structure.closed "disk" {
    label = structure.field type.text {};
    size = structure.field type.integer {default = 5;};
  };
  open_machine = structure.open "machine" {name = structure.field type.text {};};
in [
  {
    name = "a text conforms to the type text";
    outcome = type.errors {
      type = type.text;
      value = "oro";
    };
    expectation = [];
  }
  {
    name = "an integer against the type text is a type mismatch";
    outcome = type.errors {
      type = type.text;
      value = 3;
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "an element of a list is checked at its index";
    outcome = type.errors {
      type = type.list type.text;
      value = ["a" 2];
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [1];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "an entry of a map is checked at its key";
    outcome = type.errors {
      type = type.map type.integer;
      value = {
        a = 1;
        b = "two";
      };
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = ["b"];
        expectation = "an integer";
        finding = "a text";
      }
    ];
  }
  {
    name = "nothing conforms to an option";
    outcome = type.errors {
      type = type.option type.text;
      value = null;
    };
    expectation = [];
  }
  {
    name = "the value of an option is checked against its element";
    outcome = type.errors {
      type = type.option type.text;
      value = 4;
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "a text outside an enumeration is a type mismatch";
    outcome = type.errors {
      type = type.enumeration ["bios" "uefi"];
      value = "coreboot";
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text among bios, uefi";
        finding = "a text";
      }
    ];
  }
  {
    name = "a closed structure refuses an unknown field and a missing field without a default";
    outcome = type.errors {
      type = disk;
      value = {colour = "red";};
    };
    expectation = [
      {
        variant = "unknown_field";
        path = ["colour"];
        structure_name = "disk";
      }
      {
        variant = "missing_field";
        path = ["label"];
        structure_name = "disk";
      }
    ];
  }
  {
    name = "an open structure refuses a field no extension declares";
    outcome = type.errors {
      type = open_machine;
      value = {
        name = "oro";
        tuner = "radio";
      };
    };
    expectation = [
      {
        variant = "unknown_field";
        path = ["tuner"];
        structure_name = "machine";
      }
    ];
  }
]
```

Create `core/module_system/structure/tests/README.md`:

```markdown
# The cases of the concept structure

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/module_system/structure/tests/default.nix`:

```nix
{module_system}: let
  inherit (module_system) cost structure type;
  machine = structure.open "machine" {name = structure.field type.text {};};
  closed_machine = structure.closed "machine" {name = structure.field type.text {};};
  tuner_field = structure.field type.text {default = "radio";};
in [
  {
    name = "a field without a stated cost costs an activation";
    outcome = (structure.field type.text {}).cost.name;
    expectation = "activation";
  }
  {
    name = "a field retains its stated cost and default";
    outcome = let
      field = structure.field type.integer {
        default = 5;
        cost = cost.installation;
      };
    in {
      cost = field.cost.name;
      inherit (field) default;
    };
    expectation = {
      cost = "installation";
      default = 5;
    };
  }
  {
    name = "an extension adds its field to an open structure";
    outcome = let
      extended = structure.extension machine {tuner = tuner_field;};
    in {
      names = builtins.attrNames extended.fields;
      inherit (extended) declaration_errors;
    };
    expectation = {
      names = ["name" "tuner"];
      declaration_errors = [];
    };
  }
  {
    name = "an extension of a closed structure is a structure closure";
    outcome = (structure.extension closed_machine {tuner = tuner_field;}).declaration_errors;
    expectation = [
      {
        variant = "structure_closure";
        structure_name = "machine";
        field_name = "tuner";
      }
    ];
  }
  {
    name = "an extension that adds a field without a default is a default absence";
    outcome = (structure.extension machine {tuner = structure.field type.text {};}).declaration_errors;
    expectation = [
      {
        variant = "default_absence";
        structure_name = "machine";
        field_name = "tuner";
      }
    ];
  }
  {
    name = "two extensions that add the same field are a field collision";
    outcome = (structure.extension (structure.extension machine {tuner = tuner_field;}) {tuner = tuner_field;}).declaration_errors;
    expectation = [
      {
        variant = "field_collision";
        structure_name = "machine";
        field_name = "tuner";
      }
    ];
  }
]
```

- [ ] **Step 2: Name the concepts and list the cases**

Replace the whole content of `core/module_system/default.nix` with:

```nix
let
  error = import ./error;
  cost = import ./cost;
  type = import ./type {inherit error;};
  structure = import ./structure {inherit error cost;};
in {
  inherit error cost type structure;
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
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  module_system = import ../../../core/module_system;
  cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {inherit cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 3: Run the gate and see it fail**

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 1; the evaluation reports `error: path '.../core/module_system/type/default.nix' does not exist`.

- [ ] **Step 4: Write the concepts**

Create `core/module_system/type/README.md`:

```markdown
# Type

The types of values and locations: `text`, `integer`, `boolean`, `derivation`, `list`, `map`,
`option`, `enumeration`, a structure from `structure`, and `adapter`, the location of exactly one
adapter of a port. `errors` checks a value against a type and returns every error with its path.
`items` and `children` walk a value along its type with `builtins.genericClosure`, so no function
recurses; the record and the filling compose their results from the same walk.
```

Create `core/module_system/type/default.nix`:

```nix
{error}: let
  derivation_presence = value: builtins.isAttrs value && (value.type or null) == "derivation";
  selection_presence = value: builtins.isAttrs value && (value.module_system_variant or null) == "selection";
  adapter_presence = value: builtins.isAttrs value && (value.module_system_variant or null) == "adapter";
  attribute_set_presence = value: builtins.isAttrs value && !(derivation_presence value) && !(selection_presence value) && !(adapter_presence value);
  finding = value:
    if builtins.isString value
    then "a text"
    else if builtins.isInt value
    then "an integer"
    else if builtins.isBool value
    then "a boolean"
    else if builtins.isFloat value
    then "a floating point number"
    else if builtins.isPath value
    then "a path"
    else if builtins.isList value
    then "a list"
    else if builtins.isFunction value
    then "a function"
    else if value == null
    then "nothing"
    else if derivation_presence value
    then "a derivation"
    else if selection_presence value
    then "an adapter of the port ${value.adapter.port.name}"
    else if adapter_presence value
    then "the adapter ${value.name} without its settings"
    else "an attribute set";
  expectations = {
    text = _: "a text";
    integer = _: "an integer";
    boolean = _: "a boolean";
    derivation = _: "a derivation";
    list = _: "a list";
    map = _: "a map";
    option = type: "nothing or ${expectation type.element}";
    enumeration = type: "a text among ${builtins.concatStringsSep ", " type.names}";
    structure = type: "a structure ${type.name}";
    adapter = type: "an adapter of the port ${type.port.name}";
  };
  expectation = type: expectations.${type.variant} type;
  conformities = {
    text = _: builtins.isString;
    integer = _: builtins.isInt;
    boolean = _: builtins.isBool;
    derivation = _: derivation_presence;
    list = _: builtins.isList;
    map = _: attribute_set_presence;
    option = _: _: true;
    enumeration = type: value: builtins.isString value && builtins.elem value type.names;
    structure = _: attribute_set_presence;
    adapter = _: selection_presence;
  };
  conformity = subject: conformities.${subject.type.variant} subject.type subject.value;
  item = {
    path,
    depth,
    type,
    value,
  }: {
    key = builtins.toJSON {inherit path depth;};
    inherit path depth type value;
  };
  field_items = parent:
    map (name:
      item {
        path = parent.path ++ [name];
        depth = parent.depth + 1;
        type = parent.type.fields.${name}.type;
        value = parent.value.${name};
      })
    (builtins.filter (name: builtins.hasAttr name parent.type.fields) (builtins.attrNames parent.value));
  child_listings = {
    text = _: [];
    integer = _: [];
    boolean = _: [];
    derivation = _: [];
    enumeration = _: [];
    list = parent:
      builtins.genList (index:
        item {
          path = parent.path ++ [index];
          depth = parent.depth + 1;
          type = parent.type.element;
          value = builtins.elemAt parent.value index;
        })
      (builtins.length parent.value);
    map = parent:
      map (name:
        item {
          path = parent.path ++ [name];
          depth = parent.depth + 1;
          type = parent.type.element;
          value = parent.value.${name};
        })
      (builtins.attrNames parent.value);
    option = parent:
      if parent.value == null
      then []
      else [
        (item {
          inherit (parent) path;
          depth = parent.depth + 1;
          type = parent.type.element;
          inherit (parent) value;
        })
      ];
    structure = field_items;
    adapter = parent: [
      (item {
        inherit (parent) path;
        depth = parent.depth + 1;
        type = parent.value.adapter.settings;
        value = parent.value.settings;
      })
    ];
  };
  children = parent:
    if conformity parent && !(port_difference parent)
    then child_listings.${parent.type.variant} parent
    else [];
  port_difference = parent: parent.type.variant == "adapter" && parent.value.adapter.port.name != parent.type.port.name;
  structure_errors = parent:
    map (name:
      error.unknown_field {
        path = parent.path ++ [name];
        structure_name = parent.type.name;
      })
    (builtins.filter (name: !(builtins.hasAttr name parent.type.fields)) (builtins.attrNames parent.value))
    ++ map (name:
      error.missing_field {
        path = parent.path ++ [name];
        structure_name = parent.type.name;
      })
    (builtins.filter (name: !(builtins.hasAttr name parent.value) && !(builtins.hasAttr "default" parent.type.fields.${name})) (builtins.attrNames parent.type.fields));
  item_errors = parent:
    if !(conformity parent)
    then [
      (error.type_mismatch {
        inherit (parent) path;
        expectation = expectation parent.type;
        finding = finding parent.value;
      })
    ]
    else if port_difference parent
    then [
      (error.port_mismatch {
        inherit (parent) path;
        expectation = parent.type.port.name;
        finding = parent.value.adapter.port.name;
      })
    ]
    else if parent.type.variant == "structure"
    then structure_errors parent
    else [];
  items = {
    type,
    value,
    path ? [],
  }:
    builtins.genericClosure {
      startSet = [
        (item {
          inherit path type value;
          depth = 0;
        })
      ];
      operator = children;
    };
  composition = compositions: arguments: let
    walked_items = items arguments;
    table = builtins.listToAttrs (map (walked_item: {
        name = walked_item.key;
        value = compositions.${walked_item.type.variant} walked_item (map (child: table.${child.key}) (children walked_item));
      })
      walked_items);
  in
    table.${(builtins.head walked_items).key};
in {
  text = {variant = "text";};
  integer = {variant = "integer";};
  boolean = {variant = "boolean";};
  derivation = {variant = "derivation";};
  list = element: {
    variant = "list";
    inherit element;
  };
  map = element: {
    variant = "map";
    inherit element;
  };
  option = element: {
    variant = "option";
    inherit element;
  };
  enumeration = names: {
    variant = "enumeration";
    inherit names;
  };
  adapter = port: {
    variant = "adapter";
    inherit port;
  };
  inherit items children composition expectation finding selection_presence;
  errors = arguments: builtins.concatMap item_errors (items arguments);
}
```

Create `core/module_system/structure/README.md`:

```markdown
# Structure

A structure is a type with named fields. `closed` declares one that no extension changes, `open`
one that an `extension` adds fields to, and every field an extension adds has a default. A
`field` has its type, its cost and maybe its default. A value never contains a field its
structure lacks, whether the structure is open or closed. An extension that breaks a rule
records its errors in `declaration_errors`.
```

Create `core/module_system/structure/default.nix`:

```nix
{
  error,
  cost,
}: let
  structure_value = openness: name: fields: {
    variant = "structure";
    inherit name openness fields;
    declaration_errors = [];
  };
  extension = structure: fields: let
    names = builtins.attrNames fields;
    closure_errors =
      if structure.openness == "open"
      then []
      else
        map (field_name:
          error.structure_closure {
            structure_name = structure.name;
            inherit field_name;
          })
        names;
    collision_errors = map (field_name:
      error.field_collision {
        structure_name = structure.name;
        inherit field_name;
      })
    (builtins.filter (name: builtins.hasAttr name structure.fields) names);
    absence_errors = map (field_name:
      error.default_absence {
        structure_name = structure.name;
        inherit field_name;
      })
    (builtins.filter (name: !(builtins.hasAttr "default" fields.${name})) names);
  in
    structure
    // {
      fields = structure.fields // fields;
      declaration_errors = structure.declaration_errors ++ closure_errors ++ collision_errors ++ absence_errors;
    };
in {
  closed = structure_value "closed";
  open = structure_value "open";
  field = type: declaration:
    {
      inherit type;
      cost = declaration.cost or cost.activation;
    }
    // (
      if builtins.hasAttr "default" declaration
      then {inherit (declaration) default;}
      else {}
    );
  inherit extension;
}
```

- [ ] **Step 5: Format, stage and run the gate**

Run: `alejandra --quiet core nix && alejandra --check core nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 21 cases agree with their expectation.`

- [ ] **Step 6: Commit**

```bash
git add core nix
git commit --message "feat(module_system): types, structures and extensions, checked by a walk without recursion"
```

### Task 5: Ports, adapters and contributions

**Files:**
- Create: `core/module_system/port/{default.nix,README.md}`
- Create: `core/module_system/adapter/{default.nix,README.md}`, `core/module_system/adapter/tests/{default.nix,README.md}`
- Create: `core/module_system/contribution/{default.nix,README.md}`
- Modify: `core/module_system/type/tests/default.nix`, `core/module_system/default.nix`, `nix/flake/checks/default.nix` (replace each whole)

**Interfaces:**
- Consumes: `module_system.error`, `module_system.structure`, `module_system.type`.
- Produces:
  - `module_system.port declaration`: `{ module_system_variant = "port"; name; adapter_cost; settings; interface; dependencies; reception; }`. `name` and `adapter_cost` are required; `settings` and `interface` default to empty closed structures, `dependencies` to `{}`, and `reception`, the structure of the contributions the port receives, to `null`. A dependency is a location type: `type.adapter port`, `type.option (type.adapter port)` or `type.list (type.adapter port)`.
  - `module_system.adapter declaration`: `{ module_system_variant = "adapter"; port; name; dependencies; implementation; receivers; settings; declaration_errors; }`, callable with its settings. `port`, `name` and `implementation` are required; `settings` defaults to an empty closed structure, `dependencies` to `{}` and `receivers`, the ports it contributes to, to `[]`. Its `settings` is the closed structure `<port name>/<adapter name>` of the fields of its port and its own; its `dependencies` are those of its port and its own. `declaration_errors` names every setting and dependency it declares twice and every dependency that is no location of adapters. A call yields the selection `{ module_system_variant = "selection"; adapter; settings; }`. `implementation { settings, dependencies, contributions }` yields `{ interface ? {}; contributions ? []; }`.
  - `module_system.contribution receiver value`: `{ module_system_variant = "contribution"; receiver; value; }`.

- [ ] **Step 1: Write the cases first**

Create `core/module_system/adapter/tests/README.md`:

```markdown
# The cases of the concept adapter

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/module_system/adapter/tests/default.nix`:

```nix
{module_system}: let
  inherit (module_system) adapter cost port structure type;
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    settings = structure.closed "bootloader" {menu_timeout = structure.field type.integer {default = 5;};};
  };
  grub = adapter {
    port = bootloader_port;
    name = "grub_bios";
    settings = structure.closed "grub_bios" {package = structure.field type.text {default = "grub";};};
    implementation = _: {};
  };
in [
  {
    name = "a port without settings, interface, dependencies and reception states empty ones";
    outcome = let
      bare_port = port {
        name = "startup.kernel";
        adapter_cost = cost.reboot;
      };
    in {
      settings = builtins.attrNames bare_port.settings.fields;
      interface = builtins.attrNames bare_port.interface.fields;
      inherit (bare_port) dependencies reception;
    };
    expectation = {
      settings = [];
      interface = [];
      dependencies = {};
      reception = null;
    };
  }
  {
    name = "an adapter takes the settings of its port and its own in one structure";
    outcome = builtins.attrNames grub.settings.fields;
    expectation = ["menu_timeout" "package"];
  }
  {
    name = "an adapter that declares a setting of its port is a field collision";
    outcome =
      (adapter {
        port = bootloader_port;
        name = "limine";
        settings = structure.closed "limine" {menu_timeout = structure.field type.integer {};};
        implementation = _: {};
      }).declaration_errors;
    expectation = [
      {
        variant = "field_collision";
        structure_name = "startup.bootloader/limine";
        field_name = "menu_timeout";
      }
    ];
  }
  {
    name = "a dependency that is no location of adapters is a dependency shape";
    outcome =
      (adapter {
        port = bootloader_port;
        name = "limine";
        dependencies = {timeout = type.integer;};
        implementation = _: {};
      }).declaration_errors;
    expectation = [
      {
        variant = "dependency_shape";
        port_name = "startup.bootloader";
        adapter_name = "limine";
        dependency_name = "timeout";
      }
    ];
  }
  {
    name = "a call of an adapter with its settings is a selection";
    outcome = let
      selection = grub {menu_timeout = 3;};
    in {
      inherit (selection) module_system_variant settings;
      adapter_name = selection.adapter.name;
    };
    expectation = {
      module_system_variant = "selection";
      settings = {menu_timeout = 3;};
      adapter_name = "grub_bios";
    };
  }
]
```

Replace the whole content of `core/module_system/type/tests/default.nix` with:

```nix
{module_system}: let
  inherit (module_system) adapter cost port structure type;
  kernel_port = port {
    name = "startup.kernel";
    adapter_cost = cost.reboot;
  };
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
  };
  linux = adapter {
    port = kernel_port;
    name = "linux";
    implementation = _: {};
  };
  grub = adapter {
    port = bootloader_port;
    name = "grub_bios";
    implementation = _: {};
  };
  disk = structure.closed "disk" {
    label = structure.field type.text {};
    size = structure.field type.integer {default = 5;};
  };
  open_machine = structure.open "machine" {name = structure.field type.text {};};
  machine = structure.closed "machine" {bootloader = structure.field (type.adapter bootloader_port) {};};
in [
  {
    name = "a text conforms to the type text";
    outcome = type.errors {
      type = type.text;
      value = "oro";
    };
    expectation = [];
  }
  {
    name = "an integer against the type text is a type mismatch";
    outcome = type.errors {
      type = type.text;
      value = 3;
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "an element of a list is checked at its index";
    outcome = type.errors {
      type = type.list type.text;
      value = ["a" 2];
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [1];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "an entry of a map is checked at its key";
    outcome = type.errors {
      type = type.map type.integer;
      value = {
        a = 1;
        b = "two";
      };
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = ["b"];
        expectation = "an integer";
        finding = "a text";
      }
    ];
  }
  {
    name = "nothing conforms to an option";
    outcome = type.errors {
      type = type.option type.text;
      value = null;
    };
    expectation = [];
  }
  {
    name = "the value of an option is checked against its element";
    outcome = type.errors {
      type = type.option type.text;
      value = 4;
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "a text outside an enumeration is a type mismatch";
    outcome = type.errors {
      type = type.enumeration ["bios" "uefi"];
      value = "coreboot";
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text among bios, uefi";
        finding = "a text";
      }
    ];
  }
  {
    name = "a closed structure refuses an unknown field and a missing field without a default";
    outcome = type.errors {
      type = disk;
      value = {colour = "red";};
    };
    expectation = [
      {
        variant = "unknown_field";
        path = ["colour"];
        structure_name = "disk";
      }
      {
        variant = "missing_field";
        path = ["label"];
        structure_name = "disk";
      }
    ];
  }
  {
    name = "an open structure refuses a field no extension declares";
    outcome = type.errors {
      type = open_machine;
      value = {
        name = "oro";
        tuner = "radio";
      };
    };
    expectation = [
      {
        variant = "unknown_field";
        path = ["tuner"];
        structure_name = "machine";
      }
    ];
  }
  {
    name = "a location of a bootloader refuses an adapter of the kernel";
    outcome = type.errors {
      type = machine;
      value = {bootloader = linux {};};
    };
    expectation = [
      {
        variant = "port_mismatch";
        path = ["bootloader"];
        expectation = "startup.bootloader";
        finding = "startup.kernel";
      }
    ];
  }
  {
    name = "a location of a single bootloader refuses a list of bootloaders";
    outcome = type.errors {
      type = machine;
      value = {bootloader = [(grub {}) (grub {})];};
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = ["bootloader"];
        expectation = "an adapter of the port startup.bootloader";
        finding = "a list";
      }
    ];
  }
  {
    name = "an adapter without its settings is no selection";
    outcome = type.errors {
      type = machine;
      value = {bootloader = grub;};
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = ["bootloader"];
        expectation = "an adapter of the port startup.bootloader";
        finding = "the adapter grub_bios without its settings";
      }
    ];
  }
]
```

- [ ] **Step 2: Name the concepts and list the cases**

Replace the whole content of `core/module_system/default.nix` with:

```nix
let
  error = import ./error;
  cost = import ./cost;
  type = import ./type {inherit error;};
  structure = import ./structure {inherit error cost;};
  port = import ./port {inherit structure;};
  adapter = import ./adapter {inherit error structure;};
  contribution = import ./contribution;
in {
  inherit error cost type structure port adapter contribution;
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
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  module_system = import ../../../core/module_system;
  cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/adapter"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {inherit cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 3: Run the gate and see it fail**

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 1; the evaluation reports `error: path '.../core/module_system/port' does not exist`.

- [ ] **Step 4: Write the concepts**

Create `core/module_system/port/README.md`:

```markdown
# Port

A port is the record of a concept: its `name`, the cost of replacing its adapter, its settings,
its interface, its dependencies and the structure of the contributions it receives. A port names
no tool.
```

Create `core/module_system/port/default.nix`:

```nix
{structure}: declaration: {
  module_system_variant = "port";
  inherit (declaration) name adapter_cost;
  settings = declaration.settings or (structure.closed "${declaration.name} settings" {});
  interface = declaration.interface or (structure.closed "${declaration.name} interface" {});
  dependencies = declaration.dependencies or {};
  reception = declaration.reception or null;
}
```

Create `core/module_system/adapter/README.md`:

```markdown
# Adapter

An adapter implements a port. It takes the settings of its port and its own in one structure,
adds its own dependencies to those of its port, names the ports it contributes to as its
`receivers`, and has an `implementation` that yields its interface and its contributions. A call
of an adapter with its settings is a selection, the value a configuration states in a location.
```

Create `core/module_system/adapter/default.nix`:

```nix
{
  error,
  structure,
}: declaration: let
  inherit (declaration) port name;
  own_settings = declaration.settings or (structure.closed "${port.name}/${name} settings" {});
  own_dependencies = declaration.dependencies or {};
  dependencies = port.dependencies // own_dependencies;
  structure_name = "${port.name}/${name}";
  settings_collision_errors =
    map (field_name: error.field_collision {inherit structure_name field_name;})
    (builtins.filter (field_name: builtins.hasAttr field_name port.settings.fields) (builtins.attrNames own_settings.fields));
  dependency_collision_errors = map (field_name:
    error.field_collision {
      structure_name = "${structure_name} dependencies";
      inherit field_name;
    })
  (builtins.filter (dependency_name: builtins.hasAttr dependency_name port.dependencies) (builtins.attrNames own_dependencies));
  dependency_shape_errors = map (dependency_name:
    error.dependency_shape {
      port_name = port.name;
      adapter_name = name;
      inherit dependency_name;
    })
  (builtins.filter (dependency_name: !(builtins.elem dependencies.${dependency_name}.variant ["adapter" "option" "list"]) || (dependencies.${dependency_name}.variant != "adapter" && dependencies.${dependency_name}.element.variant != "adapter")) (builtins.attrNames dependencies));
in {
  module_system_variant = "adapter";
  inherit port name dependencies;
  inherit (declaration) implementation;
  receivers = declaration.receivers or [];
  settings = structure.closed structure_name (port.settings.fields // own_settings.fields);
  declaration_errors = settings_collision_errors ++ dependency_collision_errors ++ dependency_shape_errors ++ port.settings.declaration_errors ++ own_settings.declaration_errors;
  __functor = adapter: settings: {
    module_system_variant = "selection";
    inherit adapter settings;
  };
}
```

Create `core/module_system/contribution/README.md`:

```markdown
# Contribution

A contribution is a value an adapter returns for another port, its receiver, such as a service
for the service manager. The build checks it against the reception of its receiver and hands it
to the adapter of that port.
```

Create `core/module_system/contribution/default.nix`:

```nix
receiver: value: {
  module_system_variant = "contribution";
  inherit receiver value;
}
```

- [ ] **Step 5: Format, stage and run the gate**

Run: `alejandra --quiet core nix && alejandra --check core nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 29 cases agree with their expectation.` Among them: a location of a single bootloader refuses a list of bootloaders, which is how two bootloaders cannot be written down.

- [ ] **Step 6: Commit**

```bash
git add core nix
git commit --message "feat(module_system): ports, adapters with their selections, and contributions"
```

### Task 6: Records and the filling of defaults

**Files:**
- Create: `core/module_system/record/{default.nix,README.md}`, `core/module_system/record/tests/{default.nix,README.md}`
- Create: `core/module_system/filling/{default.nix,README.md}`, `core/module_system/filling/tests/{default.nix,README.md}`
- Modify: `core/module_system/default.nix`, `nix/flake/checks/default.nix` (replace each whole)

**Interfaces:**
- Consumes: `module_system.type` (`items`, `children`).
- Produces:
  - `module_system.record.text { type, value, path ? [] }`: the canonical text of a well typed value. A structure writes its name and its fields in their order and leaves out every field equal to its default; a selection writes `<port name>/<adapter name>` and the record of its settings; a derivation writes its output path.
  - `module_system.record.digest { type, value, path ? [] }`: the SHA-256 of the record in hexadecimal, 64 characters.
  - `module_system.filling { type, value, path ? [] }`: the well typed value with every default its type declares, deep in the value and in the settings of every selection.

- [ ] **Step 1: Write the cases first**

Create `core/module_system/record/tests/README.md`:

```markdown
# The cases of the concept record

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/module_system/record/tests/default.nix`:

```nix
{module_system}: let
  inherit (module_system) adapter cost port record structure type;
  disk = structure.closed "disk" {
    label = structure.field type.text {};
    size = structure.field type.integer {default = 5;};
  };
  kernel_port = port {
    name = "startup.kernel";
    adapter_cost = cost.reboot;
  };
  linux = adapter {
    port = kernel_port;
    name = "linux";
    settings = structure.closed "linux" {version = structure.field type.text {default = "6.18";};};
    implementation = _: {};
  };
in [
  {
    name = "a field at its default is no part of the record";
    outcome =
      record.text {
        type = disk;
        value = {label = "main";};
      }
      == record.text {
        type = disk;
        value = {
          label = "main";
          size = 5;
        };
      };
    expectation = true;
  }
  {
    name = "a structure records its name and its significant fields in their order";
    outcome = record.text {
      type = disk;
      value = {
        size = 7;
        label = "main";
      };
    };
    expectation = ''"disk"{"label":"main","size":7}'';
  }
  {
    name = "a selection records its port, its adapter and its settings";
    outcome = record.text {
      type = type.adapter kernel_port;
      value = linux {version = "6.12";};
    };
    expectation = ''"startup.kernel/linux"("startup.kernel/linux"{"version":"6.12"})'';
  }
  {
    name = "a digest is a SHA-256 in hexadecimal";
    outcome = builtins.stringLength (record.digest {
      type = disk;
      value = {label = "main";};
    });
    expectation = 64;
  }
]
```

Create `core/module_system/filling/tests/README.md`:

```markdown
# The cases of the concept filling

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/module_system/filling/tests/default.nix`:

```nix
{module_system}: let
  inherit (module_system) adapter cost filling port structure type;
  disk = structure.closed "disk" {
    label = structure.field type.text {};
    size = structure.field type.integer {default = 5;};
    note = structure.field (type.option type.text) {default = null;};
  };
  machine = structure.closed "machine" {
    disks = structure.field (type.map disk) {default = {};};
    name = structure.field type.text {};
  };
  kernel_port = port {
    name = "startup.kernel";
    adapter_cost = cost.reboot;
  };
  linux = adapter {
    port = kernel_port;
    name = "linux";
    settings = structure.closed "linux" {version = structure.field type.text {default = "6.18";};};
    implementation = _: {};
  };
in [
  {
    name = "the filling states every default deep in the value";
    outcome = filling {
      type = machine;
      value = {
        name = "oro";
        disks.main = {label = "a";};
      };
    };
    expectation = {
      name = "oro";
      disks.main = {
        label = "a";
        size = 5;
        note = null;
      };
    };
  }
  {
    name = "the filling states the defaults of the settings of a selection";
    outcome =
      (filling {
        type = type.adapter kernel_port;
        value = linux {};
      }).settings;
    expectation = {version = "6.18";};
  }
]
```

- [ ] **Step 2: Name the concepts and list the cases**

Replace the whole content of `core/module_system/default.nix` with:

```nix
let
  error = import ./error;
  cost = import ./cost;
  type = import ./type {inherit error;};
  structure = import ./structure {inherit error cost;};
  record = import ./record {inherit type;};
  port = import ./port {inherit structure;};
  adapter = import ./adapter {inherit error structure;};
  contribution = import ./contribution;
  filling = import ./filling {inherit type;};
in {
  inherit error cost type structure record filling port adapter contribution;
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
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  module_system = import ../../../core/module_system;
  cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {inherit cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 3: Run the gate and see it fail**

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 1; the evaluation reports `error: path '.../core/module_system/record/default.nix' does not exist`.

- [ ] **Step 4: Write the concepts**

Create `core/module_system/record/README.md`:

```markdown
# Record

The record of a value is its canonical text along its type: a structure writes its name and its
fields in their order, and leaves out every field whose value equals its default, so a value has
one record whatever defaults it states. `digest` is the SHA-256 of the record and names the value,
so two equal selections are one node of a build.
```

Create `core/module_system/record/default.nix`:

```nix
{type}: let
  text_record = value: builtins.toJSON (builtins.unsafeDiscardStringContext value);
  compositions = {
    text = item: _: text_record item.value;
    integer = item: _: toString item.value;
    boolean = item: _:
      if item.value
      then "true"
      else "false";
    derivation = item: _: text_record item.value.outPath;
    enumeration = item: _: text_record item.value;
    list = _: child_records: "[${builtins.concatStringsSep "," child_records}]";
    map = item: child_records: "{${builtins.concatStringsSep "," (builtins.genList (index: "${text_record (builtins.elemAt (builtins.attrNames item.value) index)}:${builtins.elemAt child_records index}") (builtins.length child_records))}}";
    option = item: child_records:
      if item.value == null
      then "none"
      else "some(${builtins.head child_records})";
    structure = item: child_records: let
      names = builtins.filter (name: builtins.hasAttr name item.type.fields) (builtins.attrNames item.value);
      entries = builtins.genList (index: {
        name = builtins.elemAt names index;
        record = builtins.elemAt child_records index;
      }) (builtins.length names);
      significant_entries = builtins.filter (entry: !(builtins.hasAttr "default" item.type.fields.${entry.name}) || item.value.${entry.name} != item.type.fields.${entry.name}.default) entries;
    in "${text_record item.type.name}{${builtins.concatStringsSep "," (map (entry: "${text_record entry.name}:${entry.record}") significant_entries)}}";
    adapter = item: child_records: "${text_record "${item.value.adapter.port.name}/${item.value.adapter.name}"}(${builtins.head child_records})";
  };
  record_text = type.composition compositions;
in {
  text = record_text;
  digest = arguments: builtins.hashString "sha256" (builtins.unsafeDiscardStringContext (record_text arguments));
}
```

Create `core/module_system/filling/README.md`:

```markdown
# Filling

The filling of a value states every default its type declares, deep in the value and in the
settings of every selection. An adapter receives its settings filled.
```

Create `core/module_system/filling/default.nix`:

```nix
{type}: let
  compositions = {
    text = item: _: item.value;
    integer = item: _: item.value;
    boolean = item: _: item.value;
    derivation = item: _: item.value;
    enumeration = item: _: item.value;
    list = _: child_values: child_values;
    map = item: child_values:
      builtins.listToAttrs (builtins.genList (index: {
        name = builtins.elemAt (builtins.attrNames item.value) index;
        value = builtins.elemAt child_values index;
      }) (builtins.length child_values));
    option = item: child_values:
      if item.value == null
      then null
      else builtins.head child_values;
    structure = item: child_values: let
      names = builtins.filter (name: builtins.hasAttr name item.type.fields) (builtins.attrNames item.value);
      stated_values = builtins.listToAttrs (builtins.genList (index: {
        name = builtins.elemAt names index;
        value = builtins.elemAt child_values index;
      }) (builtins.length names));
      default_names = builtins.filter (name: !(builtins.hasAttr name item.value) && builtins.hasAttr "default" item.type.fields.${name}) (builtins.attrNames item.type.fields);
      default_values = builtins.listToAttrs (map (name: {
          inherit name;
          value = item.type.fields.${name}.default;
        })
        default_names);
    in
      default_values // stated_values;
    adapter = item: child_values: item.value // {settings = builtins.head child_values;};
  };
in
  type.composition compositions
```

- [ ] **Step 5: Format, stage and run the gate**

Run: `alejandra --quiet core nix && alejandra --check core nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 35 cases agree with their expectation.`

- [ ] **Step 6: Commit**

```bash
git add core nix
git commit --message "feat(module_system): the record and digest of a value, and the filling of its defaults"
```

### Task 7: The use case assembly

**Files:**
- Create: `application/assembly/{default.nix,README.md}`
- Create: `application/assembly/tests/{default.nix,README.md}`, `application/assembly/tests/fixture/{default.nix,README.md}`
- Modify: `nix/flake/checks/default.nix` (replace it whole)

**Interfaces:**
- Consumes: the whole value `module_system`.
- Produces: `import ./application/assembly {inherit module_system;}`, a function `{ structure, configuration }` that yields either `{ errors; }` with a list that is not empty, or `{ errors = []; interfaces; contributions; manifest; }`:
  - `interfaces` and `contributions` map the digest of every node to its interface and to the values it contributes.
  - `manifest` lists every node, ordered by its first path: `{ digest; paths; port_name; adapter_name; adapter_cost; setting_costs; }`, where `paths` lists every path that selects it and `setting_costs` maps every setting to the name of its cost.
  - The errors come in stages, and a later stage runs only once the earlier ones are empty: the errors of the value and of the declarations; the dependency errors and a cycle; the errors of contributions; the errors of interfaces.
  - Equal selections are one node. A dependency resolves to every node of its port in the configuration: `type.adapter` takes exactly one and yields its interface, `type.option` takes at most one and yields its interface or `null`, `type.list` yields the list of interfaces. An adapter that names a port among its `receivers` comes before the adapter of that port, and a contributor that depends on its receiver is a cycle.

- [ ] **Step 1: Write the fixture and the cases first**

Create `application/assembly/tests/fixture/README.md`:

```markdown
# Fixture

A small domain for the cases of the assembly: a kernel, a bootloader that depends on it, a service
manager that receives services, an audio server, text editors, and two ports that depend on each
other.
```

Create `application/assembly/tests/fixture/default.nix`:

```nix
{module_system}: let
  inherit (module_system) adapter contribution cost port structure type;
  kernel_port = port {
    name = "startup.kernel";
    adapter_cost = cost.reboot;
    interface = structure.closed "kernel interface" {image = structure.field type.text {};};
  };
  service = structure.closed "service" {program = structure.field type.text {};};
  service_manager_port = port {
    name = "services.service_manager";
    adapter_cost = cost.reboot;
    reception = service;
    interface = structure.closed "service manager interface" {programs = structure.field (type.list type.text) {};};
  };
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    settings = structure.closed "bootloader settings" {menu_timeout = structure.field type.integer {default = 5;};};
    dependencies = {kernel = type.adapter kernel_port;};
    interface = structure.closed "bootloader interface" {menu = structure.field type.text {};};
  };
  editor_port = port {
    name = "environment.text_editor";
    adapter_cost = cost.activation;
  };
  audio_port = port {
    name = "audio.server";
    adapter_cost = cost.activation;
  };
  alpha_port = port {
    name = "alpha";
    adapter_cost = cost.activation;
    dependencies = {beta = type.adapter beta_port;};
  };
  beta_port = port {
    name = "beta";
    adapter_cost = cost.activation;
    dependencies = {alpha = type.adapter alpha_port;};
  };
in {
  machine = structure.closed "machine" {
    bootloader = structure.field (type.option (type.adapter bootloader_port)) {default = null;};
    kernel = structure.field (type.option (type.adapter kernel_port)) {default = null;};
    spare_kernels = structure.field (type.list (type.adapter kernel_port)) {default = [];};
    service_manager = structure.field (type.option (type.adapter service_manager_port)) {default = null;};
    audio = structure.field (type.option (type.adapter audio_port)) {default = null;};
    text_editors = structure.field (type.list (type.adapter editor_port)) {default = [];};
    alpha = structure.field (type.option (type.adapter alpha_port)) {default = null;};
    beta = structure.field (type.option (type.adapter beta_port)) {default = null;};
  };
  linux = adapter {
    port = kernel_port;
    name = "linux";
    settings = structure.closed "linux" {version = structure.field type.text {};};
    implementation = {settings, ...}: {interface.image = "vmlinuz-${settings.version}";};
  };
  stray_kernel = adapter {
    port = kernel_port;
    name = "stray_kernel";
    implementation = _: {
      interface.image = "vmlinuz";
      contributions = [(contribution service_manager_port {program = "stray";})];
    };
  };
  grub = adapter {
    port = bootloader_port;
    name = "grub_bios";
    receivers = [service_manager_port];
    implementation = {
      settings,
      dependencies,
      ...
    }: {
      interface.menu = "timeout=${toString settings.menu_timeout} linux=${dependencies.kernel.image}";
      contributions = [(contribution service_manager_port {program = "grub-menu-writer";})];
    };
  };
  runit = adapter {
    port = service_manager_port;
    name = "runit";
    implementation = {contributions, ...}: {interface.programs = map (entry: entry.program) contributions;};
  };
  pipewire = adapter {
    port = audio_port;
    name = "pipewire";
    receivers = [service_manager_port];
    implementation = _: {contributions = [(contribution service_manager_port {program = 3;})];};
  };
  neovim = adapter {
    port = editor_port;
    name = "neovim";
    implementation = _: {};
  };
  zed = adapter {
    port = editor_port;
    name = "zed";
    implementation = _: {};
  };
  alpha = adapter {
    port = alpha_port;
    name = "alpha";
    implementation = _: {};
  };
  beta = adapter {
    port = beta_port;
    name = "beta";
    implementation = _: {};
  };
}
```

Create `application/assembly/tests/README.md`:

```markdown
# The cases of the use case assembly

Every case assembles a configuration of the fixture and compares its outcome with its expectation.
```

Create `application/assembly/tests/default.nix`:

```nix
{module_system}: let
  assembly = import ../. {inherit module_system;};
  fixture = import ./fixture {inherit module_system;};
  inherit (fixture) alpha beta grub linux machine neovim pipewire runit stray_kernel zed;
  configuration_assembly = configuration:
    assembly {
      structure = machine;
      inherit configuration;
    };
  complete_assembly = configuration_assembly {
    bootloader = grub {menu_timeout = 3;};
    kernel = linux {version = "6.18";};
    service_manager = runit {};
    text_editors = [(zed {}) (neovim {}) (zed {})];
  };
  manifest_entry = port_name: builtins.head (builtins.filter (entry: entry.port_name == port_name) complete_assembly.manifest);
in [
  {
    name = "a complete configuration assembles without errors";
    outcome = complete_assembly.errors;
    expectation = [];
  }
  {
    name = "the manifest lists every selected adapter once with every path that selects it";
    outcome =
      map (entry: {
        inherit (entry) port_name adapter_name paths adapter_cost setting_costs;
      })
      complete_assembly.manifest;
    expectation = [
      {
        port_name = "startup.bootloader";
        adapter_name = "grub_bios";
        paths = [["bootloader"]];
        adapter_cost = "migration";
        setting_costs = {menu_timeout = "activation";};
      }
      {
        port_name = "startup.kernel";
        adapter_name = "linux";
        paths = [["kernel"]];
        adapter_cost = "reboot";
        setting_costs = {version = "activation";};
      }
      {
        port_name = "services.service_manager";
        adapter_name = "runit";
        paths = [["service_manager"]];
        adapter_cost = "reboot";
        setting_costs = {};
      }
      {
        port_name = "environment.text_editor";
        adapter_name = "zed";
        paths = [["text_editors" 0] ["text_editors" 2]];
        adapter_cost = "activation";
        setting_costs = {};
      }
      {
        port_name = "environment.text_editor";
        adapter_name = "neovim";
        paths = [["text_editors" 1]];
        adapter_cost = "activation";
        setting_costs = {};
      }
    ];
  }
  {
    name = "an adapter receives the interface of its dependency and its filled settings";
    outcome = complete_assembly.interfaces.${(manifest_entry "startup.bootloader").digest};
    expectation = {menu = "timeout=3 linux=vmlinuz-6.18";};
  }
  {
    name = "a receiver receives the contributions of its contributors";
    outcome = complete_assembly.interfaces.${(manifest_entry "services.service_manager").digest};
    expectation = {programs = ["grub-menu-writer"];};
  }
  {
    name = "a dependency on a single adapter that the configuration lacks is a dependency absence";
    outcome = (configuration_assembly {bootloader = grub {};}).errors;
    expectation = [
      {
        variant = "dependency_absence";
        path = ["bootloader"];
        dependency_name = "kernel";
        port_name = "startup.kernel";
      }
    ];
  }
  {
    name = "a dependency on a single adapter that the configuration selects twice is a dependency excess";
    outcome =
      (configuration_assembly {
        bootloader = grub {};
        kernel = linux {version = "6.18";};
        spare_kernels = [(linux {version = "6.12";})];
        service_manager = runit {};
      }).errors;
    expectation = [
      {
        variant = "dependency_excess";
        path = ["bootloader"];
        dependency_name = "kernel";
        port_name = "startup.kernel";
        count = 2;
      }
    ];
  }
  {
    name = "a setting of the wrong type and an unknown setting are errors at their paths";
    outcome =
      (configuration_assembly {
        bootloader = grub {
          menu_timeout = "3";
          colour = 1;
        };
      }).errors;
    expectation = [
      {
        variant = "unknown_field";
        path = ["bootloader" "colour"];
        structure_name = "startup.bootloader/grub_bios";
      }
      {
        variant = "type_mismatch";
        path = ["bootloader" "menu_timeout"];
        expectation = "an integer";
        finding = "a text";
      }
    ];
  }
  {
    name = "a contribution to a port that is not among the receivers is a receiver absence";
    outcome =
      (configuration_assembly {
        kernel = stray_kernel {};
        service_manager = runit {};
      }).errors;
    expectation = [
      {
        variant = "receiver_absence";
        path = ["kernel" "contributions" 0];
        port_name = "services.service_manager";
      }
    ];
  }
  {
    name = "a contribution is checked against the reception of its receiver";
    outcome =
      (configuration_assembly {
        audio = pipewire {};
        service_manager = runit {};
      }).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = ["audio" "contributions" 0 "program"];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "adapters that depend on each other are a cycle";
    outcome =
      map (entry: entry.variant)
      (configuration_assembly {
        alpha = alpha {};
        beta = beta {};
      }).errors;
    expectation = ["cycle"];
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
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  module_system = import ../../../core/module_system;
  cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "application/assembly"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {inherit cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add application nix && nix flake check --print-build-logs`
Expected: exit code 1; the evaluation reports `error: path '.../application/assembly/default.nix' does not exist`.

- [ ] **Step 3: Write the use case**

Create `application/assembly/README.md`:

```markdown
# Assembly

The use case `assembly` checks a configuration against its structure, gathers its selections into
nodes by their digest, resolves the dependencies of every node, refuses a cycle, runs every
implementation with its filled settings, the interfaces of its dependencies and the
contributions it receives, checks every contribution and interface, and yields the interfaces,
the contributions and the manifest. It returns its errors in stages, so an error never hides
behind a consequence of an earlier one.
```

Create `application/assembly/default.nix`:

```nix
{module_system}: {
  structure,
  configuration,
}: let
  inherit (module_system) error filling record type;
  value_errors = type.errors {
    type = structure;
    value = configuration;
  };
  selection_entries =
    map (item: {
      name = record.digest {inherit (item) type value;};
      value = item;
    })
    (builtins.filter (item: item.type.variant == "adapter" && type.selection_presence item.value && item.value.adapter.port.name == item.type.port.name) (type.items {
      type = structure;
      value = configuration;
    }));
  first_selections = builtins.listToAttrs selection_entries;
  grouped_selections = builtins.groupBy (entry: entry.name) selection_entries;
  nodes =
    builtins.mapAttrs (digest: item: {
      inherit digest;
      inherit (item) path;
      paths = map (entry: entry.value.path) grouped_selections.${digest};
      inherit (item.value) adapter;
      settings = filling {
        type = item.value.adapter.settings;
        value = item.value.settings;
      };
    })
    first_selections;
  node_list = builtins.attrValues nodes;
  adapters = builtins.listToAttrs (map (node: {
      name = "${node.adapter.port.name}/${node.adapter.name}";
      value = node.adapter;
    })
    node_list);
  declaration_errors = structure.declaration_errors ++ builtins.concatMap (adapter: adapter.declaration_errors) (builtins.attrValues adapters);
  port_nodes = builtins.groupBy (node: node.adapter.port.name) node_list;
  dependency_port_name = dependency_type:
    if dependency_type.variant == "adapter"
    then dependency_type.port.name
    else dependency_type.element.port.name;
  resolutions = builtins.mapAttrs (_: node:
    builtins.mapAttrs (dependency_name: dependency_type: let
      port_name = dependency_port_name dependency_type;
      candidates = port_nodes.${port_name} or [];
      count = builtins.length candidates;
    in {
      inherit candidates;
      errors =
        if dependency_type.variant == "adapter" && count == 0
        then [
          (error.dependency_absence {
            inherit (node) path;
            inherit dependency_name port_name;
          })
        ]
        else if dependency_type.variant != "list" && count > 1
        then [
          (error.dependency_excess {
            inherit (node) path;
            inherit dependency_name port_name count;
          })
        ]
        else [];
    })
    node.adapter.dependencies)
  nodes;
  dependency_errors = builtins.concatMap (node_resolutions: builtins.concatMap (resolution: resolution.errors) (builtins.attrValues node_resolutions)) (builtins.attrValues resolutions);
  receptions = builtins.groupBy (reception: reception.port_name) (builtins.concatMap (node:
    map (receiver: {
      port_name = receiver.name;
      contributor = node.digest;
    })
    node.adapter.receivers)
  node_list);
  predecessors = builtins.mapAttrs (digest: node:
    builtins.concatMap (resolution: map (candidate: candidate.digest) resolution.candidates) (builtins.attrValues resolutions.${digest})
    ++ map (reception: reception.contributor) (receptions.${node.adapter.port.name} or []))
  nodes;
  removal_states = builtins.genericClosure {
    startSet = [
      {
        key = 0;
        remaining = builtins.mapAttrs (_: _: true) nodes;
      }
    ];
    operator = state: let
      free_digests = builtins.filter (digest: !(builtins.any (predecessor: builtins.hasAttr predecessor state.remaining) predecessors.${digest})) (builtins.attrNames state.remaining);
    in
      if free_digests == []
      then []
      else [
        {
          key = state.key + 1;
          remaining = builtins.removeAttrs state.remaining free_digests;
        }
      ];
  };
  cyclic_remainder = (builtins.elemAt removal_states (builtins.length removal_states - 1)).remaining;
  cyclic_predecessor = digest: builtins.head (builtins.filter (predecessor: builtins.hasAttr predecessor cyclic_remainder) predecessors.${digest});
  cycle_walk = builtins.genericClosure {
    startSet = [{key = builtins.head (builtins.attrNames cyclic_remainder);}];
    operator = step: [{key = cyclic_predecessor step.key;}];
  };
  walk_digests = map (step: step.key) cycle_walk;
  cycle_entry = cyclic_predecessor (builtins.elemAt walk_digests (builtins.length walk_digests - 1));
  cycle_start = builtins.head (builtins.filter (index: builtins.elemAt walk_digests index == cycle_entry) (builtins.genList (index: index) (builtins.length walk_digests)));
  cycle_length = builtins.length walk_digests - cycle_start;
  cycle_digests = builtins.genList (index: builtins.elemAt walk_digests (cycle_start + cycle_length - 1 - index)) cycle_length;
  cycle_errors =
    if cyclic_remainder == {}
    then []
    else [(error.cycle {paths = map (digest: nodes.${digest}.path) cycle_digests;})];
  results =
    builtins.mapAttrs (digest: node: let
      outcome = node.adapter.implementation {
        inherit (node) settings;
        dependencies = builtins.mapAttrs (dependency_name: dependency_type: let
          interfaces = map (candidate: results.${candidate.digest}.interface) resolutions.${digest}.${dependency_name}.candidates;
        in
          if dependency_type.variant == "list"
          then interfaces
          else if interfaces == []
          then null
          else builtins.head interfaces)
        node.adapter.dependencies;
        contributions = map (contribution: contribution.value) (builtins.filter (contribution: contribution.receiver.name == node.adapter.port.name) (builtins.concatMap (reception: results.${reception.contributor}.contributions) (receptions.${node.adapter.port.name} or [])));
      };
    in {
      interface = outcome.interface or {};
      contributions = outcome.contributions or [];
    })
    nodes;
  contribution_errors = builtins.concatMap (node:
    builtins.concatLists (builtins.genList (index: let
      contribution = builtins.elemAt results.${node.digest}.contributions index;
      path = node.path ++ ["contributions" index];
    in
      if !(builtins.any (receiver: receiver.name == contribution.receiver.name) node.adapter.receivers)
      then [
        (error.receiver_absence {
          inherit path;
          port_name = contribution.receiver.name;
        })
      ]
      else if contribution.receiver.reception == null
      then [
        (error.reception_absence {
          inherit path;
          port_name = contribution.receiver.name;
        })
      ]
      else
        type.errors {
          type = contribution.receiver.reception;
          inherit (contribution) value;
          inherit path;
        }) (builtins.length results.${node.digest}.contributions)))
  node_list;
  interface_errors = builtins.concatMap (node:
    type.errors {
      type = node.adapter.port.interface;
      value = results.${node.digest}.interface;
      path = node.path ++ ["interface"];
    })
  node_list;
  manifest = map (node: {
    inherit (node) digest paths;
    port_name = node.adapter.port.name;
    adapter_name = node.adapter.name;
    adapter_cost = node.adapter.port.adapter_cost.name;
    setting_costs = builtins.mapAttrs (_: field: field.cost.name) node.adapter.settings.fields;
  }) (builtins.sort (left: right: builtins.toJSON left.path < builtins.toJSON right.path) node_list);
  early_errors = value_errors ++ declaration_errors;
  graph_errors = dependency_errors ++ cycle_errors;
in
  if early_errors != []
  then {errors = early_errors;}
  else if graph_errors != []
  then {errors = graph_errors;}
  else if contribution_errors != []
  then {errors = contribution_errors;}
  else if interface_errors != []
  then {errors = interface_errors;}
  else {
    errors = [];
    interfaces = builtins.mapAttrs (_: result: result.interface) results;
    contributions = builtins.mapAttrs (_: result: map (contribution: contribution.value) result.contributions) results;
    inherit manifest;
  }
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet application core nix && alejandra --check application core nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add application core nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 45 cases agree with their expectation.`

- [ ] **Step 5: Commit**

```bash
git add application nix
git commit --message "feat(assembly): assemble a configuration into interfaces, contributions and a manifest"
```

### Task 8: The architecture as built

**Files:**
- Modify: `docs/ARCHITECTURE.md`, the sections "A port", "An adapter", "How many adapters a location takes" and the step "Collect" of "The assembly"

**Interfaces:**
- Consumes: the module system of Tasks 3 to 7.
- Produces: an architecture whose examples are the forms the module system accepts.

- [ ] **Step 1: State the port and the adapter as built**

In `docs/ARCHITECTURE.md`, replace this text:

````markdown
### A port

A port is a record the core declares. It names its concept and nothing of any tool.

```nix
# core/startup/bootloader/default.nix
{ core }: core.port {
  name = "bootloader";
  authority = core.authority.machine;
  dependencies = ports: { kernels = ports.startup.kernel; storage = ports.storage; };
  settings = core.structure {
    menu_timeout = core.field core.types.duration { default = 5; cost = core.cost.activation; };
  };
  interface = core.structure { boot_files = ...; boot_code = ...; };
  adapter_cost = core.cost.migration;
}
```

| Field | What it states |
|---|---|
| `name` | the concept |
| `authority` | whether the port belongs to the machine or to the environment of an account |
| `dependencies` | the ports whose interface an adapter of this port receives |
| `settings` | the settings every adapter of the port shares, each with the cost of a change of its value |
| `interface` | what the port offers to the ports that depend on it |
| `adapter_cost` | the cost of replacing one adapter of the port by another |

### An adapter

An adapter is a constructor. Only an adapter knows its tool.

```nix
# adapter/bootloader/grub_bios/default.nix
{ core, ports, packages }: core.adapter {
  port = ports.startup.bootloader;
  name = "grub_bios";
  settings = core.structure { package = core.field core.types.package { default = packages.grub2; }; };
  implementation = { settings, dependencies }: { interface = { ... }; contributions = [ ... ]; };
}
```

Its constructor takes the settings of its port and its own settings in one structure. A name that
both declare is an error of the adapter.
````

with this text:

````markdown
### A port

A port is a record the core declares. It names its concept and nothing of any tool.

```nix
# core/startup/bootloader/default.nix
{core}: let
  inherit (core.module_system) cost port structure type;
in
  port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    dependencies = {kernel = type.adapter core.startup.kernel;};
    settings = structure.closed "bootloader settings" {
      menu_timeout = structure.field type.integer {default = 5;};
    };
    interface = structure.closed "bootloader interface" {menu = structure.field type.text {};};
  }
```

| Field | What it states |
|---|---|
| `name` | the concept |
| `adapter_cost` | the cost of replacing one adapter of the port by another |
| `dependencies` | the ports whose interface an adapter of this port receives, each as a location: `type.adapter`, `type.option` or `type.list` of a port |
| `settings` | the settings every adapter of the port shares, each with the cost of a change of its value |
| `interface` | what the port offers to the ports that depend on it |
| `reception` | the structure of the contributions the port receives, or `null` |

The general domain adds the authority of a port: whether it belongs to the machine or to the
environment of an account.

### An adapter

An adapter is a constructor. Only an adapter knows its tool.

```nix
# adapter/bootloader/grub_bios/default.nix
{
  core,
  packages,
}: let
  inherit (core.module_system) adapter contribution structure type;
in
  adapter {
    port = core.startup.bootloader;
    name = "grub_bios";
    settings = structure.closed "grub_bios" {package = structure.field type.derivation {default = packages.grub2;};};
    receivers = [core.services.service_manager];
    implementation = {
      settings,
      dependencies,
      contributions,
    }: {
      interface = {menu = "...";};
      contributions = [(contribution core.services.service_manager {program = "...";})];
    };
  }
```

Its constructor takes the settings of its port and its own settings in one structure. A name that
both declare is an error of the adapter. The ports it contributes to are its `receivers`, and its
implementation receives its filled settings, the interfaces of its dependencies and the
contributions its port receives.
````

- [ ] **Step 2: State the types of locations as built**

In `docs/ARCHITECTURE.md`, replace this text:

```markdown
| `core.types.adapter ports.startup.bootloader` | exactly one |
| `core.types.option (core.types.adapter ...)` | none or one |
| `core.types.list (core.types.adapter ...)` | any number |
| `core.types.map (core.types.adapter ...)` | any number, each under its name |
```

with this text:

```markdown
| `type.adapter core.startup.bootloader` | exactly one |
| `type.option (type.adapter ...)` | none or one |
| `type.list (type.adapter ...)` | any number |
| `type.map (type.adapter ...)` | any number, each under its name |
```

- [ ] **Step 3: State the order of contributors**

In `docs/ARCHITECTURE.md`, replace this text:

```markdown
   translates it: `runit` turns a `Service` into a service directory. A contribution never
   depends on the result of the port that receives it, so the build has two phases and no cycle.
```

with this text:

```markdown
   translates it: `runit` turns a `Service` into a service directory. An adapter names the ports
   it contributes to as its `receivers`, so the build orders every contributor before its
   receiver, and a contributor that depends on its receiver is a cycle.
```

- [ ] **Step 4: Run the gate**

Run: `nix flake check --print-build-logs`
Expected: exit code 0; the gate `word` reads the changed document too.

- [ ] **Step 5: Commit**

```bash
git add docs/ARCHITECTURE.md
git commit --message "docs: state the port, the adapter and the order of contributors as the module system builds them"
```

## After this plan

M2 follows in a plan of its own: the general domain with `Machine`, `Account`, `Authority`, `Environment` and `Configuration`, the authority of a port, and the permissions with their grants and roles, built on this module system. Its cases include the two values that only the general domain makes inexpressible: alice with a bootloader, and a default editor that is not among the editors of its environment.

---

