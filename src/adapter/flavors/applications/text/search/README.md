# Search

The port `flavors.(flavor).applications.text.search`, a role of an account and an `Option`: the
programs that find a text in the files below a directory, a list of adapters side by side: its node
selects them by their names in `adapter`, such as `adapter = [ "ripgrep" ];`, and keeps the settings
of each under `adapters.<name>`. The settings of the node are what a person decides about a search,
for every tool it selects.

- `paths` names the files a search reads. `hidden_files` is `inclusion` by default, so a search
  reads hidden files as well, or `exclusion`. `exclusions` are the patterns of the paths a search
  never reads, in the form of a pattern of git, `.git/*` by default.
- `case` is how a search compares the case of letters: `distinction` distinguishes capitals from small
  letters, `indifference` never does, and `capital_distinction`, the default, distinguishes them
  only once the pattern contains a capital.
- `lines` names how a search shows a line it finds. A line longer than its `width`, 150 columns by
  default, or none for no limit, is cut, and its `overflow` is `preview`, its start, by default,
  or `omission`, nothing of it.

Every tool reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one. The setting `appearance` is the exception of the appearance for the
tools: every field it states replaces that of the flavor for them alone, none is stated by
default, and `appearance.theme.presence = "absence"` declines the theme, so the tools keep the
look of their programs.
