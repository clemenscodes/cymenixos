# Desktop

Boots a machine of the platform Linux in QEMU whose flavor `desktop` is the base of a desktop:
elogind as its login, turnstile as its account services, dbus as its message bus, linux_pam as
its stack of authentication, polkit as its authorization, which grants alice `graphics.use` in
an active local session, rtkit, pipewire as the sound server of the machine, mesa for its
graphics, and greetd, which starts Hyprland for alice. The flavor states the concerns every role
reads: the theme catppuccin, the fonts of fontconfig with Iosevka and Noto Color Emoji, and the
keyboard of xkb. The preferences of alice state her terminal kitty, her shell zsh with the prompt
starship, neovim as her default editor, whose command her associations of xdg_mime name in
`EDITOR`, the file manager yazi, the directories of xdg_user_dirs,
the player mpv, the music server mpd, the agent of keys gnupg, the sound server of a person
pipewire, and the desktop Hyprland with the panel quickshell and the notifications of swaync.
Bob is a user without preferences, whom a program service logs in on `tty3` once elogind and
turnstile answer.

A program service of the machine probes that Hyprland runs for alice and with it her panel, that
her login shell is zsh, that her home contains the files of kitty, starship, neovim, yazi and mpv,
each owned by her, that the environment of her session names `EDITOR`, that pipewire,
wireplumber, mpd and gpg-agent run as her, and that once the session bus of bob runs, his session
has none of her services and none of those programs runs as him. It reports each on the serial
console. The gate fails unless the console states the last report within 20 seconds from the start
of QEMU, or as soon as greetd reports an error, and then shows the output of the session of alice
from the disk. The configuration of neovim is foreign code in `foreign_code`.
