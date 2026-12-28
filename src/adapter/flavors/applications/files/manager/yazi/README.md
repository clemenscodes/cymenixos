# Yazi

The adapter `yazi` of the port `flavors.(flavor).applications.files.manager`: yazi,
started as `y` from `yazi.desktop`, the default application of directories, `inode/directory`, with
the programs its previews and plugins call in the profile of the account: file, ffmpegthumbnailer,
unar, poppler, jq, fd, exiftool, mediainfo, glow, hexyl, eza and rsync, and
wl-clipboard where the desktop of the account, `flavors.(flavor).session.desktop`, shows its windows
through Wayland, or where the account has no desktop. Every interactive zsh of the account defines the
function `y` of `foreign_code/initialization.zsh`, which the adapter offers in the channel
`shell`, and which runs yazi and changes into the directory yazi was in
when it quit. Where the port states the `binding` of its `shell`, such as `^o`, that key runs `y`,
so it opens yazi in the working directory. Every shortcut of the manager becomes an alias of the
shell, which runs `y` with the directory the shortcut names below the home, such as `D` with
`y "$HOME/Downloads"`, and a shortcut that names no directory of the account is an error at its key.
The program `y` of `foreign_code/y.sh` in the profile runs yazi the same way for a caller outside
zsh, such as `yazi.desktop`, but changes no directory of its caller, since a program cannot change
the directory of the process that started it. Both texts are files of the account retained as they are,
so the program retains the options of bash its text was made for, and shellcheck skips the two
warnings its text raises.

Yazi brings no tool of another role. Its plugin `fzf` calls the tools of the selection of the shell
of the account, `flavors.(flavor).session.shell.selection`, its plugin `zoxide` the tools of the
navigation, `flavors.(flavor).session.shell.navigation`, and its search by content the tools of the
search of text, `flavors.(flavor).applications.text.search`, each read as an optional dependency
of yazi alone. The package of yazi, built from its `package` without ripgrep, fzf and zoxide among
the programs it brings on its path, puts the directory of the `program` of every tool of those
roles on its path instead, so yazi runs the tools the account chose, with their own packages. Where
the account has no tool of one of those roles, the keymap leaves out its key through `noop`: `z` of
the plugin `fzf`, `Z` of the plugin `zoxide` and `S` of the search by content, so no key of yazi
calls a program that is not there.

Every file below `foreign_code` is a file of the account. yazi installs no program of another role:
every part of a file that calls the program of another role is a file of its own whose placeholder
the `command` of the interface of that role of the account fills, and which is left out where the
account has no such role.

- `.config/yazi/yazi.toml` starts with the `listing` of the port, whether it shows hidden files and
  the targets of links, and the `preview` of the settings, the `delay` of an image and its largest
  `size`, 30 milliseconds and 600 by 900 pixels by default, as in yazi. The text of
  `foreign_code/yazi.toml` follows: it opens every file in the editor, shows the state of git beside
  every file, and previews archives, Markdown, media and every other file through piper and
  mediainfo, with the style of glow that follows the mode of the theme, `dark` or `light`, or
  `auto` without a theme. A video opens in the default player of
  `flavors.(flavor).applications.media.player` (`video_opener.toml`), an image in the default
  viewer of `flavors.(flavor).applications.images.viewer` (`image_opener.toml`), every media type
  the default viewer of `flavors.(flavor).applications.documents.viewer` names, such as a PDF, in
  that viewer (`document_opener.toml`, after a rule for every media type), and a table of CSV is
  previewed by the default viewer of `flavors.(flavor).applications.text.viewer`
  (`table_previewer.toml`). The default editor of `flavors.(flavor).applications.text.editors`
  edits every other file (`editor_opener.toml`): it blocks yazi where its `surface` is a
  `terminal`, and runs on its own where it is a `window`. Without a default editor, yazi retains its
  own opener, which runs `EDITOR`. The `openers` of the settings decline each role: an `editor` of
  `false` retains the opener of yazi, and `documents`, `videos` or `images` of `false` leave that
  kind of file to the rules of yazi, each `true` by default. The `table` of the `preview`, `true`
  by default, or `false`, leaves a table to the previewers of yazi.
- `.config/yazi/keymap.toml` contains the `bindings` of the settings, none by default, each with its
  `keys`, its `commands` and an optional `description`, such as
  `{ keys = [ "n" ]; commands = [ "plugin toggle-pane max-preview" ]; }`. Where the `deletion` of
  the port is `erasure`, `d` removes the selected files at once instead of moving them to the trash.
  `g i` runs the default client of the version control of the account, the default adapter of
  `flavors.(flavor).applications.development.version_control.clients`, through the plugin
  `version-control` (`client_binding.toml`). An account without a default client has no `g i`.
- `.config/yazi/init.lua` sets up the plugins git and full-border with rounded borders, and shows
  the target of a link and the owner and group of the hovered file in the status line, in the
  magenta of the terminal palette of the theme where the account has a theme, else in the magenta of
  the terminal. Where the
  account has a prompt, `flavors.(flavor).session.shell.prompt`, it sets up the plugin `prompt`,
  which shows that prompt in the header (`prompt_setup.lua`).

The plugins full-border, git, mediainfo, piper, rsync, smart-enter and toggle-pane are copied below
`.config/yazi/plugins`. The plugin `version-control` is the plugin `lazygit` of yazi, whose call of
lazygit becomes the `command` of the default client, and the plugin `prompt` is the plugin
`starship` of yazi, whose call of starship becomes the program and the arguments of the
`rendering` of the prompt. Each is written beside the license of its plugin. The `plugins` of the
settings decline either: a `version_control` of `false` leaves out the plugin of the client and
`g i`, and a `prompt` of `false` leaves out the plugin of the prompt and its setup, each `true` by
default.

Where the account has a theme, `flavors.(flavor).appearance.theme`, `foreign_code/palette.toml`
filled with its palette is `.config/yazi/theme.toml`, which colors the manager, the modes, the
status, the dialogs and the types of files, and leaves the icons and the syntax to yazi. The
exception of the appearance at the manager, its setting `appearance`, binds over the theme through
`core.concern`, so `appearance.theme.palette.accent` gives the manager an accent of its
own where the account has a theme. Without a theme, yazi shows its own.

Where the account has a default terminal, `flavors.(flavor).applications.terminal`, yazi hands
the portals of the flavor, `flavors.(flavor).display.portals`, the backend `termfilechooser`, the
file chooser of the terminal, for the interface `org.freedesktop.impl.portal.FileChooser`, so the
frontend of the portals asks it for every file a program requests and no machine names it, and
`.config/xdg-desktop-portal-termfilechooser/config` makes it run
`foreign_code/termfilechooser_wrapper.sh`, which opens yazi in the terminal that `TERMCMD` names,
else in the default terminal of the account, to pick a file, several files, a directory or the location
to save a file, starting in the home. It hands yazi the path the portal suggests as an argument of
its own, never inside the text of a shell, so no name of a file runs as a command. An account
without a default terminal has no file chooser of yazi, and neither has an account whose settings
state the `file_chooser` as `false` instead of `true`, its default. A flavor without portals
receives no backend, and the file chooser stays unused.

It supports the interface `linux` of the system and offers its realization in the channels `applications`,
`home`, `shell` and `portals` of that interface, its desktop entry, `yazi.desktop`, in the channel
`applications`, beside its command, and its function `y` as code of zsh in the channel `shell`. Its aliases reach the shell of the account through its interface, `aliases`.
