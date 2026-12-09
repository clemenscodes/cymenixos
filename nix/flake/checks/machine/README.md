# Machine

The one machine of the gates, booted once in QEMU, as the owner decided on 2026-12-09: a machine of
the platform Linux whose flavor `desktop` is the base of a desktop:
elogind as its login, runit as its account services, dbus as its message bus, linux_pam as
its stack of authentication, polkit as its authorization, which grants alice `graphics.use` in
an active local session, and `realtime_scheduling.use` in any session, and acknowledges the escalations of the service
account `sunshine`, rtkit, pipewire as the sound server of the machine, mesa for its
graphics, sunshine as its remote desktop, greetd, which starts Hyprland for alice, and fontconfig as
the fonts of the machine, while its hierarchy brings DejaVu Sans below `/usr/share/fonts` as a
program of its own, outside the packages of fontconfig. The flavor states the concerns every role
reads: the theme catppuccin, the fonts of fontconfig with Iosevka and Noto Color Emoji, and the
keyboard of xkb. The preferences of alice state her terminal kitty, her shell zsh with the prompt
starship, neovim as her default editor, whose command her associations of xdg_mime name in
`EDITOR`, the file manager yazi, the directories of xdg_user_dirs,
the player mpv, the music server mpd, the agent of keys gnupg, the sound server of a person
pipewire, and the desktop Hyprland with the panel quickshell, which serves her notifications itself, so she
states no center of the notifications beside it.
Bob is a user without preferences, whom a program service logs in on `tty3` once elogind
responds.

A program service of the machine probes that Hyprland runs for alice and with it her panel, that
her login shell is zsh, that her home contains the files of kitty, starship, neovim, yazi and mpv,
each owned by her, that the environment of her session names `EDITOR`, that pipewire,
wireplumber, mpd and gpg-agent run as her, that a thread of her pipewire, which her account services start,
runs with the realtime scheduling `SCHED_FIFO` or `SCHED_RR` through her grant, and that once the session bus of bob runs, his session
has none of her services, none of those programs runs as him, and polkit refuses him the realtime
scheduling of RealtimeKit, since he has no grant of it. Then it probes that `fc-list` of root lists
`/usr/share/fonts/truetype/DejaVuSans.ttf` and leaves no cache of fontconfig in
`/var/cache/fontconfig`, so fontconfig reads `/usr/share/fonts` through the cache the hierarchy
built with the generation and scans no font. It then restarts the service
`account_services_alice` of the init while her session runs and probes that her session bus is
still the same process, so the services of an account run on through a restart of their
supervision, then restarts her session bus alone and probes that pipewire and gpg-agent run, that
a new bus runs, that her panel serves the notifications on that new bus, and that the settings
service of dconf, which that new bus starts for her, has
`WAYLAND_DISPLAY` among its variables, so the graphical session handed the new bus its variables;
the hierarchy brings dconf for that probe. It then connects `xdpyinfo` as alice to the display of
X11 of her session, which makes Hyprland start Xwayland, and probes that the log of her session
contains no report of the keymap compiler of Xwayland; the hierarchy brings Xwayland for that
probe, as the session of Hyprland of a flavor brings it. Last, it probes that the oldest process of
the service account `sunshine` names the sound socket of alice, `/run/user/<uid>/pulse/native`, in
`PULSE_SERVER` and every variable of `/etc/environment` in its environment, that Sunshine has found
an encoder of H.264, which shows that it captures the display of QEMU through kernel mode setting,
and that the service account opens the sound socket of alice through `socat`. It reports each on
the serial console. The step fails unless the console states the last report within 20 seconds from the start
of QEMU, or as soon as greetd reports an error, and then shows the output of the session of alice
from the disk. The configuration of neovim is foreign code in `foreign_code`.
