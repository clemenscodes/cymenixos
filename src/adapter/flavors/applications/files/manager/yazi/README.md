# Yazi

The adapter `yazi` of the port `flavors.(flavor).applications.files.manager`: yazi,
started as `y` from `yazi.desktop`, with the programs its previews and plugins call in the profile
of the person: file, ffmpegthumbnailer, unar, poppler, jq, fd, ripgrep, fzf, zoxide, wl-clipboard,
exiftool, mediainfo, glow, hexyl, eza and rsync. Every interactive zsh of the person defines the
function `y` of `foreign_code/initialization.zsh`, which the adapter hands to the port
`flavors.(flavor).session.shell`, and which runs yazi and changes into the directory yazi was in
when it quit, and binds control and o to `y`, so the key opens yazi in the working directory. Every
shortcut of the manager becomes an alias of the shell, which runs `y` with the directory the
shortcut names below the home, such as `D` with `y "$HOME/Downloads"`. A default shortcut of the
port that names no directory of the person is left out, and a shortcut the person states that names
no directory of the person is an error at its key; a shortcut is a default while its name and its
directory are those of a default of the port. The program `y` of `foreign_code/y.sh` in the profile
runs yazi the same way for a caller outside zsh, such as `yazi.desktop`, but changes no directory of
its caller, since a program cannot change the directory of the process that started it. Both texts are files of the person kept as they are, so the
program keeps the options of bash its text was made for, and shellcheck skips the two warnings its
text raises.

Every file below `foreign_code` is a file of the person. yazi installs no program of another role:
every part of a file that calls the program of another role is a file of its own whose placeholder
the `command` of the interface of that role of the person fills, and which is left out where the
person has no such role.

- `.config/yazi/yazi.toml` shows hidden files, opens every file in the editor, shows the state of
  git beside every file, and previews archives, Markdown, media and every other file through piper
  and mediainfo. A video opens in the default player of
  `flavors.(flavor).applications.media.player` (`video_opener.toml`), an image in the
  default viewer of `flavors.(flavor).applications.images.viewer` (`image_opener.toml`),
  and a table of CSV is previewed by the default viewer of
  `flavors.(flavor).applications.text.viewer` (`table_previewer.toml`).
- `.config/yazi/keymap.toml` copies the selected files to the clipboard as a list of addresses with
  `y`, enters a directory or opens a file with `l`, removes files at once with `d`, enlarges the
  preview with `n` and copies with rsync with `R`. `g i` runs the default client of the version
  control of the person, the default adapter of
  `flavors.(flavor).applications.development.version_control.clients`, through the plugin
  `version-control` (`client_binding.toml`). A person without a default client has no `g i`.
- `.config/yazi/init.lua` sets up the plugins git and full-border with rounded borders, and shows
  the target of a link and the owner and group of the hovered file in the status line. Where the
  person has a prompt, `flavors.(flavor).session.shell.prompt`, it sets up the plugin `prompt`,
  which shows that prompt in the header (`prompt_setup.lua`).

The plugins full-border, git, mediainfo, piper, rsync, smart-enter and toggle-pane are copied below
`.config/yazi/plugins`. The plugin `version-control` is the plugin `lazygit` of yazi, whose call of
lazygit becomes the `command` of the default client, and the plugin `prompt` is the plugin
`starship` of yazi, whose call of starship becomes the program and the arguments of the
`rendering` of the prompt. Each is placed beside the license of its plugin.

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
without a default terminal has no file chooser of yazi. The frontend of the portals asks it only
where the `preferences` of `flavors.(flavor).display.portals` name the backend `termfilechooser`
for the interface `org.freedesktop.impl.portal.FileChooser` and its `backends` contain
`xdg-desktop-portal-termfilechooser`.
