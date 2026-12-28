# VS Code

The adapter `vscode` of the port `flavors.(flavor).applications.text.editors`: Visual Studio Code,
from the package of its settings, `vscode` of nixpkgs by default, a program of the account, started
as `code` from `code.desktop`. It reads the keyring of its flavor,
`flavors.(flavor).security.keyring`, from the channel `keyring` of the interface `linux`: where
the flavor has one, VS Code starts with `--password-store=` and the store of Electron for the
`protocol` the keyring offers there,
`gnome-libsecret` for the Secret Service, and
retains its secrets there, since it recognizes no keyring of its own under Hyprland. It starts with the `arguments` of the family `chromium_runtime` and the
hint `--ozone-platform-hint=auto`, so it chooses Wayland itself in a session of Wayland and never
runs through XWayland there, and X11 in a session of X11. It depends on no desktop, since the
desktop receives the key bindings of the mail clients, which read the viewer of documents, which
reads the editors, so a dependency of an editor on the desktop is a cycle. As the default editor of
its node, it states its command `code` in `EDITOR` in every session of its user. Every alias of its
setting `shell.aliases`, none by default, is an alias of the shell of the account, such as `vsc =
"code ."`. `.vscode` and `.config/Code` persist on a machine whose home
is erased at every start.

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
  the `nvim` it finds among the programs of the account, none by default.
- `which_key.bindings` are the bindings of the menu of which-key, such as the ones a configuration
  of neovim exports, so both editors share their keys. A binding has its `key`, its `name` and its
  `kind`: `bindings`, a group of further `bindings`, `command` or `commands`, with its `command`,
  its `commands`, its `arguments` and its `condition`. A binding inside a group is never a group.

Every extension is a link below `.vscode/extensions` of the home. When the list of extensions
changes, the invocation of `extension_registry.sh` removes the registry of extensions and lets VS Code
build it again from the directory, with every extension the account installed by hand. The invocation
runs the command line of the package itself, without the arguments of Chromium for the window,
which the command line does not know.

`.config/Code/User/settings.json` is `foreign_code/settings.json`, which turns off every update, the
chat and its agents, telemetry and the italics of every theme. The adapter adds the behaviour its
settings declare, each left to VS Code by default unless its default is named below:

- `editing.formatting.saving`, `true` where every save formats the text, or `false`;
- `editing.saving.trigger`, `delay`, `focus_change` or `window_change`, the moment VS Code saves
  by itself, or `null`, the default, where it never saves by itself and the settings state `off`,
  and `editing.saving.delay`, the duration of a save on `delay`;
- `editing.line_ending`, `lf` or `crlf`, the end of every line of a new file;
- `layout.minimap` and `layout.scroll_bars`, each `true` where VS Code shows it, or `false`;
- `terminal.scrollback.lines`, the lines the terminal retains, and
  `terminal.scrollback.restoration.lines`, the lines it restores into a session it reopens;
- `terminal.selection.copying_automation`, `true` where a selection in the terminal is copied at
  once, or `false`;
- `trust.banner`, the banner of a workspace without trust: `dismissal` by default, as VS Code has
  it, which shows it until the account dismisses it, `permanence`, which always shows it, or
  `null`, which never shows it; the settings always state it, and `trust.untrusted_files`, `prompt`, `opening` or `new_window`, what happens to a file from
  outside a trusted workspace.

It also adds the extensions the server over SSH installs, the server
of rust-analyzer of nixpkgs, the program of `neovim.program` and the bindings of
`which_key.bindings`, where they are stated. Where the account has a default terminal,
`flavors.(flavor).applications.terminal`, its command is the external terminal of VS
Code; without one the line is left out.

The fonts follow the monospace font of `flavors.(flavor).appearance.fonts.monospace`, which VS Code
reads itself, bound with
the exception the node of the editor states in `appearance.fonts.monospace`: where the account has
one, its family is every font of the editor, the terminal, the debug console, the chat and source
control, its size is the size of the editor, and its ligatures, `features.ligatures`, turn the
ligatures of the editor and of the terminal on or off; without one VS Code retains its own fonts.

The colors follow the theme of `flavors.(flavor).appearance.theme`, bound with the exception the
node of the editor states in `appearance.theme`: where the account has one, the theme of VS Code is
One Dark Darker for a dark mode and Default Light Modern for a light one, and
`workbench.colorCustomizations` lays the palette over it: the background and the foreground of the
editor, the selection for the selection and the current line, the shadow behind the side bar, the
activity bar, the panel, the status bar, the title bar and the tabs, the border between them, the
accent for the focus and the links, the subtext for descriptions, and the colors of an error, a
warning and a success. Without one, or where the exception is `null`, VS Code
retains its own default theme, since its foreign settings name no theme.

Its setting `icon_theme` names the theme of the icons of VS Code, `workbench.iconTheme`, such as
`vscode-icons` of the extension of the same name; none by default, so VS Code retains its own icons.
The icons of `flavors.(flavor).appearance.icons` are themes of the desktop, such as Papirus, which
VS Code cannot show, so the editor reads no port for them.

VS Code has no font of its interface of its own, so it reads no text font of the appearance.

VS Code shows a text in a window of its own. It compares two files with `code --wait --diff`, the
original and the revision following it, and merges with `code --wait --merge`, followed by the
current version, the incoming version, the base and the result. It opens a file at a line with
`code --goto @file@:@line@`, its `position`.

The former settings started zsh as a login shell in the terminal of VS Code. The adapter gives
the shell of the account its aliases through its interface and so cannot depend on
`flavors.(flavor).session.shell` as well, since the shell depends on the editors and the
dependency would be a cycle; the terminal of VS Code starts the shell of the account instead.

`.config/Code/User/keybindings.json` contains the `bindings` of its settings, none by default: a
binding has its `key` and its `command`, a command that starts with `-` removing a binding of VS
Code, and its `condition` and its `arguments`, each none by default, the `when` and the `args` of
VS Code. Since VS Code retains the order of the activity bar in its database of state alone, the
invocation of `foreign_code/view_order.sh`, after the one of the registry, a script of the account retained as it is, sorts it at every
activation: the explorer, search, tests, the debugger, source control and the containers first,
the console of moon and the extensions last, and it moves a view of files that was dragged out of
the explorer back into it. It doubles every single quote of a value it writes, so no value ends
the text of its statement, waits up to five seconds for a database another program locks, and
leaves the order as it is with an error where the database stays locked, so the activation goes
on. VS Code overwrites the order on exit when it runs during the activation.

It supports the interface `linux` of the system and offers its realization in the channels `applications`
and `home` of that interface, its desktop entry, `code.desktop`, in the channel `applications`,
beside its command. Its aliases reach the shell of the account through its interface, `aliases`.
