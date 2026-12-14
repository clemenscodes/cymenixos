# Word

Refuses every word that is wrong in every technical text, in every file of the tree outside a
directory `foreign_code`, which contains foreign code whose words are those of its tool or its
owner. `refused_forms.txt` lists every form of the refused words, the same forms Sous refuses,
and it is the one file of this repository that spells them.

It also refuses every identifier that contains a word `docs/STYLE.md` refuses in an identifier,
listed in `refused_identifier_words.txt`. An identifier is a token of letters, digits and
underscores that joins several words, either with underscores, such as `boot_index`, or with
capitals, such as `BootIndex`, and the check splits it into its words. In a file of Nix, Rust or the shell it also refuses
such a word alone where an identifier stands: a binding or an assignment, `other = ...`, a field
after a dot, `.number`, a binding of `let` or `let mut`, a function of `fn`, a parameter or a
field before a colon, a name of `inherit` and a variable of the shell, `$found` or `''${found}`,
while the operand `of=` of `dd` is the syntax of that tool. The name of a Rust test,
the function after `#[test]`, is a sentence and may contain them. `foreign_identifiers.txt` lists
the identifiers of foreign tools and libraries that the tree names, such as `elemAt` of Nix or
the option `user_allow_other` of FUSE, which the check leaves alone. The files of this directory
are left out of both checks, since they spell what they refuse.
