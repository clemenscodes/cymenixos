# Yazi

The adapter `yazi` of the port `flavors.(flavor).applications.files.manager`: yazi,
started as `y` from `yazi.desktop`, the default application of directories, `inode/directory`, with
the programs its previews and plugins call in the profile of the person: file, ffmpegthumbnailer,
unar, poppler, jq, fd, ripgrep, fzf, zoxide, exiftool, mediainfo, glow, hexyl, eza and rsync, and
wl-clipboard where the desktop of the person, `flavors.(flavor).session.desktop`, shows its windows
through Wayland, or where the person has no desktop. Every interactive zsh of the person defines the
function `y` of `foreign_code/initialization.zsh`, which the adapter hands to the port
`flavors.(flavor).session.shell`, and which runs yazi and changes into the directory yazi was in
when it quit. Where the port states the `binding` of its `shell`, such as `^o`, that key runs `y`,
so it opens yazi in the working directory. Every shortcut of the manager becomes an alias of the
shell, which runs `y` with the directory the shortcut names below the home, such as `D` with
`y "$HOME/Downloads"`, and a shortcut that names no directory of the person is an error at its key.
The program `y` of `foreign_code/y.sh` in the profile runs yazi the same way for a caller outside
zsh, such as `yazi.desktop`, but changes no directory of its caller, since a program cannot change
the directory of the process that started it. Both texts are files of the person kept as they are,
so the program keeps the options of bash its text was made for, and shellcheck skips the two
warnings its text raises.

Every file below `foreign_code` is a file of the person. yazi installs no program of another role:
every part of a file that calls the program of another role is a file of its own whose placeholder
the `command` of the interface of that role of the person fills, and which is left out where the
person has no such role.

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
  `terminal`, and runs on its own where it is a `window`. Without a default editor, yazi keeps its
  own opener, which runs `EDITOR`. The `openers` of the settings decline each role: an `editor` of
  `absence` keeps the opener of yazi, and `documents`, `videos` or `images` of `absence` leave that
  kind of file to the rules of yazi, each `presence` by default. The `table` of the `preview`,
  `presence` by default, or `absence`, leaves a table to the previewers of yazi.
- `.config/yazi/keymap.toml` contains the `bindings` of the settings, none by default, each with its
  `keys`, its `commands` and an optional `description`, such as
  `{ keys = [ "n" ]; commands = [ "plugin toggle-pane max-preview" ]; }`. Where the `deletion` of
  the port is `erasure`, `d` removes the selected files at once instead of moving them to the trash.
  `g i` runs the default client of the version control of the person, the default adapter of
  `flavors.(flavor).applications.development.version_control.clients`, through the plugin
  `version-control` (`client_binding.toml`). A person without a default client has no `g i`.
- `.config/yazi/init.lua` sets up the plugins git and full-border with rounded borders, and shows
  the target of a link and the owner and group of the hovered file in the status line, in the
  magenta of the terminal palette of the theme where the person has a theme, else in the magenta of
  the terminal. Where the
  person has a prompt, `flavors.(flavor).session.shell.prompt`, it sets up the plugin `prompt`,
  which shows that prompt in the header (`prompt_setup.lua`).

The plugins full-border, git, mediainfo, piper, rsync, smart-enter and toggle-pane are copied below
`.config/yazi/plugins`. The plugin `version-control` is the plugin `lazygit` of yazi, whose call of
lazygit becomes the `command` of the default client, and the plugin `prompt` is the plugin
`starship` of yazi, whose call of starship becomes the program and the arguments of the
`rendering` of the prompt. Each is placed beside the license of its plugin. The `plugins` of the
settings decline either: a `version_control` of `absence` leaves out the plugin of the client and
`g i`, and a `prompt` of `absence` leaves out the plugin of the prompt and its setup, each
`presence` by default.

Where the person has a theme, `flavors.(flavor).appearance.theme`, `foreign_code/palette.toml`
filled with its palette is `.config/yazi/theme.toml`, which colors the manager, the modes, the
status, the dialogs and the types of files, and leaves the icons and the syntax to yazi. The
exception of the appearance at the manager, its setting `appearance`, binds over the theme through
`core.concern`, so `appearance.theme.palette.accent` gives the manager an accent of its
own where the person has a theme. Without a theme, yazi shows its own.

Where the person has a default terminal, `flavors.(flavor).applications.terminal`, the
file chooser portal of the terminal is in the profile, and
`.config/xdg-desktop-portal-termfilechooser/config` makes it run
`foreign_code/termfilechooser_wrapper.sh`, which opens yazi in the terminal that `TERMCMD` names,
else in the default terminal of the person, to pick a file, several files, a directory or the place
to save a file, starting in the home. It hands yazi the path the portal suggests as an argument of
its own, never inside the text of a shell, so no name of a file runs as a command. A person
without a default terminal has no file chooser of yazi, and neither has a person whose settings
state the `file_chooser` as `absence` instead of `presence`, its default. The frontend of the
portals asks it only where the `preferences` of `flavors.(flavor).display.portals` name the backend
`termfilechooser` for the interface `org.freedesktop.impl.portal.FileChooser` and its `backends`
contain `xdg-desktop-portal-termfilechooser`.
