# Ripgrep

The adapter `ripgrep` of the port `flavors.(flavor).applications.text.search`: ripgrep, from
the package of its settings, `ripgrep` of nixpkgs by default, a program of the account. It writes the
settings of its node into `.config/ripgrep/ripgreprc` of the home, one argument on every line, which
`RIPGREP_CONFIG_PATH` names in every session of the account.

| Setting of the node | Argument of ripgrep |
|---|---|
| `lines.width`, or its own `lines.width` | `--max-columns`, none where both are none |
| `lines.preview` `true`, or its own `lines.preview` | `--max-columns-preview` |
| `paths.hidden_files` `true` | `--hidden` |
| every pattern of its own `exclusions` and of `paths.exclusions` | `--glob=!` and the pattern |

Its own settings supply what the node leaves to the tool: `lines.width`, 150 columns by default,
or none for no limit, `lines.preview`, `true` by default, or `false`, and `exclusions`,
`.git/*` by default, which precede the exclusions of the node.
| `case` `indifference`, `capital_distinction` | `--ignore-case`, `--smart-case` |

Its own setting `line_numbers.styles` names the styles of the number of every line it shows:
`boldface` by default, `intensity` and `underline`, each an argument `--colors=line:style:` with
`bold`, `intense` or `underline`. With the defaults of the node and its own, ripgrep cuts a line
after 150 columns and shows its start, searches hidden files but none below `.git`, matches
without regard to case while the pattern is in lower case, and prints the number of every line in
bold.

Where the search binds the theme of the flavor, three arguments before the styles colour the
output with its palette: `--colors=path:fg:` with the accent for the paths, `--colors=line:fg:`
with the subtext for the line numbers and `--colors=match:fg:` with the highlight for the
matches, each colour of the palette turned from `#rrggbb` into the `0xrr,0xgg,0xbb` of ripgrep.
The exception `appearance.theme` of the node replaces a colour for the search alone, and
`appearance.theme = null`, or a flavor without a theme, retains the colours of
ripgrep.

Its interface offers `rg` of its package as its `program`, and `rg-lines`, `line_listing.sh`
beside this file, as its `line_listing`: rg prints every line below the working directory with its
path and its number and without colours, under the settings of `.config/ripgrep/ripgreprc`.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
