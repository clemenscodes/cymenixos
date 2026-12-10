# Ripgrep

The adapter `ripgrep` of the port `flavors.(flavor).applications.text.search`: ripgrep, from
the package of its settings, `ripgrep` of nixpkgs by default, a program of the person. It writes the
settings of its node into `.config/ripgrep/ripgreprc` of the home, one argument on every line, which
`RIPGREP_CONFIG_PATH` names in every session of the person.

| Setting of the node | Argument of ripgrep |
|---|---|
| `lines.width` | `--max-columns`, none where the width is none |
| `lines.overflow` `preview` | `--max-columns-preview` |
| `paths.hidden_files` `inclusion` | `--hidden` |
| every pattern of `paths.exclusions` | `--glob=!` and the pattern |
| `case` `indifference`, `capital_distinction` | `--ignore-case`, `--smart-case` |

Its own setting `line_numbers.styles` names the styles of the number of every line it shows:
`boldface` by default, `intensity` and `underline`, each an argument `--colors=line:style:` with
`bold`, `intense` or `underline`. With the defaults of the node and its own, ripgrep cuts a line
after 150 columns and shows its start, searches hidden files but none below `.git`, matches
without regard to case while the pattern is in lower case, and prints the number of every line in
bold.
