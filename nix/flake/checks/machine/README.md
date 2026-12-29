# Machine

The one machine of the gates, booted once in QEMU, as the owner decided on 2026-12-09: a machine of
the platform Linux whose pool `system` is `entire_disk`, so it is an LVM group on the whole disk
without a table of partitions, which its first probe proves, as on oro: the volume `boot`, a vfat
at `/boot` that every GRUB reads, and the volume `vault` with the ZFS pool `vault`, whose volume
`root` at `/` is rolled back to empty at every start, `nix` at `/nix`, and `persist`, onto which
`bind_mount` retains `/usr/lib` and `/var/lib/cymenixos/packages.json`, so
every start runs on the tree of its flavor as an overlay of an empty root, and whose flavor
`desktop` is the base
of a desktop:
elogind as its login, runit as its account services, dbus as its message bus, linux_pam as
its stack of authentication, polkit as its authorization, which grants alice `graphics.use` in
an active local session, and `realtime_scheduling.use` in any session, and acknowledges the escalations of the service
account `sunshine`, rtkit, pipewire as the sound server of the machine, mesa for its
graphics, sunshine as its remote desktop, greetd, which starts Hyprland for alice, and fontconfig as
the fonts of the machine, while its userland brings DejaVu Sans below `/usr/share/fonts` as a
program of its own, outside the packages of fontconfig. The flavor states the concerns every role
reads: the theme catppuccin, the fonts of fontconfig with Iosevka and Noto Color Emoji, and the
keyboard of xkb. The preferences of alice state her terminal kitty, her shell zsh with the prompt
starship, neovim as her default editor, whose command her associations of xdg_mime name in
`EDITOR`, the file manager yazi, the directories of xdg_user_dirs,
the player mpv, the music server mpd, the agent of keys gnupg, the sound server of an account
pipewire, and the desktop Hyprland with the panel quickshell, which serves her notifications itself, so she
states no center of the notifications beside it.
Bob is a user without preferences, whom a program service logs in on `tty3` once elogind
responds.
One persisted directory, `/var/lib/menu du café`, has a space and an accent in its path, so a program
that loses such a mount before the root starts fails the probe of the persistence.

The gate is the check `machine` of `emulation.machine_check` for this configuration with the probes
of its scenario: an installer installs the machine onto a blank disk with the serial
`cymenixos-machine`, so the installer, whose own disk is `cymenixos-system`, never installs onto
itself, and the machine then starts from that disk through what its firmware starts, as a real
machine does, and every probe runs in that start. Its service
`machine_probe` runs every probe the adapters of the machine offer about themselves, among them
that Hyprland runs for alice and with it her panel, that her login shell is zsh, that her session
has her session variables, that pipewire, wireplumber, mpd and gpg-agent run as her with a
thread of her pipewire in realtime, that the root fills the entire disk without a table of
partitions, that fontconfig scanned no font into `/var/cache/fontconfig`, since it reads the cache
the root of the flavor built with the generation, that Sunshine names a sound socket it opens and
every variable of `/etc/environment`,
and that the secrets of sops are links into their generation, every directory of an account its
own with the mode 0700 and no key in memory; then the probes of its scenario, which check what
this configuration states rather than an adapter: `sv` states the service `machine_probe` by its
name alone, as a person asks for it; chrony runs and owns its persisted state, in the start after
the installation and in the one after it; once the session bus of bob runs, his session
has none of the services of alice, none of her programs runs as him, and polkit refuses him the
realtime scheduling of RealtimeKit, since he has no grant of it; `fc-list` of root lists
`/usr/share/fonts/truetype/DejaVuSans.ttf`, which the userland of the flavor brings; a restart of the service
`account_services_alice` of the init retains her session bus, so the services of an account run on
through a restart of their supervision, and after a restart of her session bus alone pipewire and
gpg-agent run again, her panel serves the notifications on the new bus and the settings service
of dconf, which the new bus starts for her, has `WAYLAND_DISPLAY` among its variables; `xdpyinfo`
of alice on the display of X11 of her session makes Hyprland start Xwayland, whose keymap compiler
reports no warning in the log of her session; and Sunshine has found an encoder of H.264, which
shows that it captures the display of QEMU through kernel mode setting. Last come the probes of
the check itself: every file of every home belongs to its account, every written secret has its
owner, its mode and the test value `emulation.secret_replacement` encrypted instead of a card,
and no process of systemd runs. It reports each on
the serial console. The gate fails unless the start reports its activation within 20 seconds from the start of QEMU
and every probe its report within the bound of the probes, or as soon as greetd or any line of `console_error_reports` reports an error, and then
shows the output of the session of alice from the disk. The configuration of neovim is foreign code in `foreign_code`.
