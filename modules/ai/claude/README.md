# Claude Code, Codex and Claude Desktop

## Shell

The Bash tool of an agent runs `$SHELL`. The login shell is zsh, which does not split unquoted
expansions into words, so `for f in $(cmd)`, `set -- $var` and `kill $(pgrep x)` silently become a
single argument. The wrappers therefore set `SHELL` to bash for the sessions of agents alone.

## Skills

Superpowers ships as a plugin, but the registry of plugins is state that changes at runtime. Its
skills are therefore installed as flat personal skills, and the prefix `superpowers:` of their
references is removed so that they resolve below `skills`.

## Hooks

Every hook is part of the global `settings.json`, so it applies to every session and repository.
Each refuses with status 2.

- `block-unsigned-commit` refuses a commit or a push that skips the signature or the verification.
  The touch of the YubiKey is the real protection; this closes the way around it.
- The hook against `pgrep` and `pkill` with `-f` exists because they match the full command line,
  which includes the wrapper of the agent, so they end its own session. It also refuses loops that
  wait for a process with `pgrep`, since such a loop may never end.
- `block-commit-attribution` refuses everything that would show an attribution to Claude outside of
  this machine. It parses the command with `shfmt`, so only real calls of `git`, `gh`, `curl` and
  similar programs count, not the same words in a path or a heredoc. It checks the command itself,
  messages read from files, every local commit before a push, and the input of MCP tools.
- `block-azure-devops-write` permits only tools of Azure DevOps that provably read. An unknown tool
  is refused, and an attempt to write ends the session. Only a person changes Azure DevOps.

## Names in herdr

herdr names every pane of Claude Code `claude`. `herdr-claude-account` reports the name of the
configuration directory instead. herdr accepts the report only once it has detected Claude in the
pane, and drops reports for a while after a Claude ended, so the program repeats it until the pane
shows the name. A name that already contains the usage remains. `herdr-claude-usage` runs as the
status line, adds the share of the weekly limit and the hours until its reset to the name, and
prints nothing, so the status line itself remains empty.

## Accounts

The empty suffix is the base account with `~/.config/claude`. Every other suffix has a
configuration directory of its own, so accounts never share credentials or sessions. Accounts with
`sharedMemory` write their memory into one directory.

Claude Code writes `settings.json` at runtime, for example on `/effort`, so the file is a writable
copy. Every activation writes it again, and changes made at runtime are lost.

## Claude Desktop

- `desktop.nix` takes the package from the apt repository of Anthropic. For a new version, read the
  last entry of `dists/stable/main/binary-amd64/Packages` there and convert its SHA256 with
  `nix hash convert --hash-algo sha256 --to sri <hex>`.
- The libraries in `appendRunpaths` are opened at runtime and do not show in `DT_NEEDED`.
- The app implements two variables that its release disables, and the build restores them.
  `CLAUDE_CODE_LOCAL_BINARY` lets the Code tab use the installed Claude Code instead of a download.
  `CLAUDE_USER_DATA_DIR` gives every account a profile and an instance of its own.
- The archive is not unpacked with `dpkg-deb -x`, because that sets the SUID bit of
  `chrome-sandbox`, which the builder refuses. Chromium uses the sandbox of user namespaces.
- `asar` drops the executable bit of unpacked files, so the build sets it again.
- Chromium selects libsecret only on desktops it knows. On Hyprland it would fall back to plain
  text, and the app then refuses to store its login, so the wrapper names the password store.
- The browser returns a login through a URL of the scheme `claude://`, which `xdg-open` gives to
  exactly one desktop entry. Every launcher records its account at the start, and
  `claudeDesktopUrlHandler` gives the URL to the account that started last.
- Chat and Cowork do not read the skills of Claude Code. Cowork loads plugins from a registry per
  account and organization and refuses symlinks out of it, so superpowers is copied there in the
  layout of an uploaded plugin. The two identifiers exist only after the first login, so the copy
  runs at every start.
- `claude_desktop_config.json` accepts only stdio servers and expands no variables. Remote servers
  run through `mcp-remote`, which performs the login. A server that names a variable has a launcher
  that reads the secret from a login shell with a minimal environment, so `.zshrc` attaches no tmux.
- `setpriv` sets a death signal for `mcp-remote`. Without it the program survives the app and
  occupies the port of the login, and every later login fails.
- The app stores its preferences in the same file, so the activation replaces `mcpServers` alone.

`mcp-remote` comes from the tarball of the registry, which contains the finished bundle. Its
`package-lock.json` was generated from a `package.json` without `devDependencies`.
