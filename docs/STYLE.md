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
  configuration, as Carte and Rust write them, so the move to Carte keeps every name.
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

## Nothing is kept for later

The code states what is, now. No shim for an older caller, no alias of a name that moved and no
code kept in case it is needed again. Code that nothing reaches is removed, and git keeps what it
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
