# Search

The port `flavors.(flavor).applications.text.search`, a role of an account and an `Option`: the
program that finds a text in the files below a directory. Its settings are what a person decides
about a search.

- `paths` names the files a search reads. `hidden_files` is `inclusion` by default, so a search
  reads hidden files as well, or `exclusion`. `exclusions` are the patterns of the paths a search
  never reads, in the form of a pattern of git, `.git/*` by default.
- `case` is how a search compares the case of letters: `distinction` distinguishes capitals from small
  letters, `indifference` never does, and `capital_distinction`, the default, distinguishes them
  only once the pattern contains a capital.
- `lines` names how a search shows a line it finds. A line longer than its `width`, 150 columns by
  default, or none for no limit, is cut, and its `overflow` is `preview`, its start, by default,
  or `omission`, nothing of it.
