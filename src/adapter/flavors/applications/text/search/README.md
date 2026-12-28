# Search

The port `flavors.(flavor).applications.text.search`, a role of an account and an `Option`: the
programs that find a text in the files below a directory, a list of adapters side by side: its node
selects them by their names in `adapter`, such as `adapter = [ "ripgrep" ];`, and retains the settings
of each under `adapters.<name>`. The settings of the node are what an account decides about a search,
for every tool it selects.

- `paths` names the files a search reads. `hidden_files` is `true` by default, so a search
  reads hidden files as well, or `false`. `exclusions` are the patterns of the paths a search
  never reads, in the form of a pattern of git, none by default, beside those a tool excludes
  itself.
- `case` is how a search compares the case of letters: `distinction` distinguishes capitals from small
  letters, `indifference` never does, and `capital_distinction`, the default, distinguishes them
  only once the pattern contains a capital.
- `lines` names how a search shows a line it finds. A line longer than its `width` in columns is cut,
  and its `preview`, `true`, shows its start, or `false`, nothing of it; each is none by
  default, so every tool retains its own.

Every tool offers its `program` in its interface, the path of its program below the directory
`bin` of its package, such as the `rg` of ripgrep, which a role that searches in a way of its own
puts on its path, such as a file manager whose search calls it, and its `line_listing`, the path of
a program that prints every line of the files below the working directory, one on every line of
its output as its path, its number and its text, joined by colons, such as
`src/main.rs:12:fn main() {`, without colours, so a tool of selection lets an account pick one of
them.

Every tool reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one. The setting `appearance` is the exception of the appearance for the
tools: every field it states replaces that of the flavor for them alone, none is stated by
default, and `appearance.theme = null` declines the theme, so the tools retain the
look of their programs.
