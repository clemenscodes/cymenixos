# Gh

The adapter `gh` of the port
`flavors.(flavor).applications.development.version_control.forges`: the command line of
GitHub with its extension gh-dash, the dashboard of pull requests and issues, both among the
programs of the account, from the `packages` of its settings, `command_line` and `dashboard`. Its
file `.config/gh/config.yml`, `foreign_code/config.yml`, reaches the repositories through the
`protocol` of the port, `ssh` or `https`, or through the protocol gh chooses by itself, where the
port states none. gh
starts the editor and the browser of the session, which the roles of the editor and the browser
name. gh finds gh-dash through the link `.local/share/gh/extensions/gh-dash` to the programs of its
package, which stays a link, since gh treats a linked extension as a local one, which it never
tries to update.

Where the flavor has a theme, `.config/gh-dash/config.yml` is `foreign_code/gh-dash.yml` filled
with the colors of its palette: the foreground for the primary text, the accent for the primary
border and the secondary text, the selection for the selected line and the faint border, the
border for the secondary border, the subtext for the faint text, the shadow for the inverted text,
and the states for errors, successes and warnings.

Its interface offers a credential for `https://github.com` and `https://gist.github.com`, the
invocation of `gh auth git-credential`, which the version control writes into its configuration.

The theme it reads is the theme of the flavor, in which the exception of the appearance of its node
replaces every field it states, through `core.concern`, so an account states another theme for
gh alone at the node of the role or in `preferences`.

Where its setting `token` states the secret of a token of GitHub, such as
`token = ./token;`, gh offers it as the secret `gh/token` of the account in `secrets` of its
home, and every interactive zsh of its user exports the token as `GH_TOKEN` from the path where
the adapter of the secrets that claims it writes it while that file is readable, through `foreign_code/token.zsh`, so gh and every other program of the shell reach GitHub
with it, and no other shell and no service of the account sees it.

It supports the interface `linux` of the system and offers its realization in the channels `home`
and `shell` of that interface.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.
