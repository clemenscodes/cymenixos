# Claude Code

The adapter `claude_code` of the port
`flavors.(flavor).applications.development.assistants`: Claude Code of its `package`
for a base account and every further account its setting `accounts` names, each on a directory of
its own, `.config/claude` for the base account and `.config/claude2` for the account `2`, so no two
accounts share credentials or sessions. Every account has its program among the programs of the
account, `claude` and `claude2`, `foreign_code/claude.sh`, which runs Claude Code on its directory
with the `arguments` of its settings, none by default, such as `--dangerously-skip-permissions`,
with an empty list of servers of the Model Context Protocol, and with bash as `SHELL`, since the
login shell zsh splits no words. Its own flags come before the arguments of the account, the list of
servers joined to its flag by `=`, so a subcommand such as `claude mcp add` receives those
arguments unchanged.

Every directory receives `CLAUDE.md` with the `instructions` of the role, where the role states
them, and the skills of superpowers 6.0.3, whose references to the namespace `superpowers:` resolve
as skills of the account. Its `settings.json` names the `model`, the `effort`, `low`, `medium`, `high`,
`xhigh` or `max`, and the `environment` of its settings, a map of variables such as
`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS`, each left to Claude Code by default, takes the mode of
permissions its setting `permission_mode` names, `confirmation` by default, which requests
consent before every action as Claude Code does by itself, `edit_acceptance`, `planning`, or
`permission_bypass`, which bypasses every prompt for permissions and its warning. Its setting
`guards`, none by default, names the hooks of `foreign_code` that run before a tool:
`unsigned_commit` refuses a command of Bash that bypasses the signing of commits, `shell_hazard`
one that matches processes by their full command line or polls them in a loop,
`commit_attribution` every command of Bash or call of a server that would send an attribution of
Claude out of the machine, which reads the messages of unpushed commits through the `git` of the
path of the session and names no package of git: the version control,
`flavors.(flavor).applications.development.version_control`, reads the editors of text, and an
editor such as Zed reads the assistants, so a dependency of Claude Code on the version control would
close a cycle, and a hook that ran a package of its own would bring a git the account never chose,
and `azure_devops_write` ends every session at a write to Azure DevOps.
Every file is a real file, which Claude Code may rewrite until the next switch, and the directories
of every account and `.config/mcp-remote` persist across a boot of an ephemeral root.

The `project_sharing` of the accounts is `false` by default, which gives every account a
directory `projects` of its own, or `true`, where the directory `projects` of the base account
serves every account, so every account sees the memory of every project and resumes the sessions
of the others.

Its interface states its `agent_server`, the server of the Agent Client Protocol that an editor
such as Zed starts: the program `claude-agent-acp` of the `package` of its setting `agent_server`,
`claude-agent-acp` of nixpkgs by default, which runs the program `claude` of the base account as
its `CLAUDE_CODE_EXECUTABLE`, so a session in the editor has the directory, the hooks and the
servers of the base account.

Every multiplexer of the shell receives through the `labels` of its interface two labels of the agent `claude`: `claude-account-label`,
whose text, `foreign_code/claude-account-name.sh`, is the name of the account, and
`claude-usage-label`, whose text, `foreign_code/claude-usage-text.sh`, is the name, the weekly usage
and the hours until the usage resets. At the start of every session a hook runs the command of the
account label, and the status line of Claude Code runs the command of the usage label every minute,
so the pane every account runs in shows its account and its usage. Each runs only where a
multiplexer offers the command, so a flavor without one changes nothing.

Its other settings are options, none by default:

- `announcement` names the package of peon-ping. Every account then has the program, the skills,
  the configuration and the sound packs of peon-ping below `hooks/peon-ping` of its directory, and
  `settings.json` plays a sound at every event of a session. Peon-ping also shows every event on
  the desktop where the flavor serves notifications through
  `flavors.(flavor).session.desktop.notifications`, through the `sender` of that port as its
  `notify-send`, unless its own setting `notifications` states `false`, and without
  the port peon-ping never notifies on the desktop.
- `desktop` names the package of Claude Desktop. Every account then has a launcher,
  `claude-desktop` and `claude-desktop2`, with a profile of its own in `.config/Claude` and
  `.config/Claude2`, whose Code tab runs the program of its account and whose Cowork receives
  superpowers as a plugin at every launch. A link `claude://` opens in the account launched last,
  the one whose login is in progress, or in the base account while no launcher has run yet. An invocation of every activation empties the list of servers in
  `claude_desktop_config.json` of every profile, through `foreign_code/claude-desktop-servers.sh`.
- `token` states the secret of a token, such as `token = ./token;` beside the setting,
  which the adapter offers as the secret `claude_code/token` of the account in `secrets` of its home
  and with which `claude-headless` runs Claude Code without a login in the browser, reading it
  where the adapter of the secrets that claims it writes it.

Where its user has a theme, an invocation of every activation sets the `theme` in `.claude.json` of every
account through `foreign_code/claude-theme.sh`, `dark-ansi` for the mode `dark_mode` and
`light-ansi` for `light_mode`, so Claude Code draws with the colors of the terminal, which the
palette of the theme fills, and retains every other state of that file. Every running session of
Claude Code writes that file too, so the invocation never overwrites it: it writes only where the
`theme` differs, into a temporary file beside it with the mode and the owner of the file, and
renames that file over it, so a session never reads half a file. The theme it reads is the
theme of the flavor, `flavors.(flavor).appearance.theme`, which it reads itself, in which the
exception of its own setting `appearance` replaces every field it states, through `core.concern`,
so `appearance.theme.mode` of its settings states another mode, and
`appearance.theme = null` leaves the theme of Claude Code to the account.

Every script is a `writeShellApplication`, so shellcheck reads it as it is built.

The scripts and the entries of the desktop are files of their own formats in
`foreign_code`, the hook `block-commit-attribution.py` among them, retained as they are.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.
