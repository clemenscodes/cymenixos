# VS Code

The adapter `vscode` of the port `flavors.(flavor).applications.text.editors.(editor)`: Visual
Studio Code, from the package of its settings, `vscode` of nixpkgs by default, a program of the
person, started as `code` from `code.desktop`. It depends on the keyring of its flavor,
`flavors.(flavor).security.keyring`: where the flavor has one, VS Code starts with
`--password-store=gnome-libsecret` and keeps its secrets there, since it recognizes no keyring of
its own under Hyprland. As the default editor of the collection, its command `code` is the one the
associations of the person name in `EDITOR`. The alias `vsc` of the shell of the person runs `code .`. `.vscode` and
`.config/Code` persist on a machine whose home is erased at every start.

Its setting `extensions` names the packages of its extensions in two lists and the settings of two
of them:

- `packages.marketplace` contains by default every extension of the editor that nixpkgs packages,
  from the theme One Dark and the icons of vscode-icons to vscode-neovim, which-key, Docker, the
  remote extensions, Nix, direnv, rust-analyzer and YAML, and any extension of the marketplace a
  configuration adds. The server that VS Code installs on a host it reaches over SSH fetches these
  extensions from the marketplace.
- `packages.machine` contains the extensions installed on the machine alone, for an extension the
  marketplace lacks.
- `neovim.program` names the `nvim` that vscode-neovim runs with its own configuration instead of
  the `nvim` it finds among the programs of the person, none by default.
- `which_key.bindings` are the bindings of the menu of which-key, such as the ones a configuration
  of neovim exports, so both editors share their keys. A binding has its `key`, its `name` and its
  `kind`: `bindings`, a group of further `bindings`, `command` or `commands`, with its `command`,
  its `commands`, its `arguments` and its `condition`. A binding inside a group is never a group.

Every extension is a link below `.vscode/extensions` of the home. When the list of extensions
changes, the step of `extension_registry.sh` removes the registry of extensions and lets VS Code
build it again from the directory, with every extension the person installed by hand.

`.config/Code/User/settings.json` is `foreign_code/settings.json`, which turns off every update,
the chat and its agents, telemetry and the italics of every theme, formats on save and keeps long
histories in the terminal. The adapter adds the extensions the
server over SSH installs, the server of rust-analyzer of nixpkgs, the program of `neovim.program`
and the bindings of `which_key.bindings`, where they are stated. Where the person has a terminal,
`flavors.(flavor).applications.terminal`, its command is the external terminal of VS Code;
without one the line is left out.

The fonts follow the monospace font of `flavors.(flavor).appearance.fonts.monospace`, bound with
the exception the node of the editor states in `appearance.fonts.monospace`: where the person has
one, its family is every font of the editor, the terminal, the debug console, the chat and source
control, and its size is the size of the editor; without one VS Code keeps its own fonts.

VS Code shows a text in a window of its own. It compares two files with `code --wait --diff`, the
original and the revision following it, and merges with `code --wait --merge`, followed by the
current version, the incoming version, the base and the result.

The former settings started zsh as a login shell in the terminal of VS Code. The adapter gives
the shell of the person its alias `vsc` and so cannot depend on `flavors.(flavor).session.shell`
as well, since a contributor that depends on its receiver is a cycle; the terminal of VS Code
starts the shell of the account instead.

`keybindings.json`, from `foreign_code`, binds the keys of vi to the explorer, the suggestions and
the quick open, and moves between editors, the side bar and the terminal with control and the keys
of vi. Since VS Code keeps the order of the activity bar in its database of state alone, the step
of `foreign_code/view_order.sh`, a script of the person kept as it is, sorts it at every
activation: the explorer, search, tests, the debugger, source control and the containers first,
the console of moon and the extensions last, and it moves a view of files that was dragged out of
the explorer back into it. VS Code overwrites the order on exit when it runs during the
activation.
