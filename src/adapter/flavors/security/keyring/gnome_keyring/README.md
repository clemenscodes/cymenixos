# GNOME Keyring

The adapter `gnome_keyring` of the port `flavors.(flavor).security.keyring`: the secret service of
GNOME. It hands the stack of every service the `services` of the port name a participant of the
kind `keyring` in each of the three phases, so the stack unlocks the keyring with the password of
the account at the login, starts its daemon when the session opens, and renews the keyring when the
password changes. The stack chooses the module that does it.

The package and the two versions of gcr are programs of the generation, so their D-Bus service
files appear at `/usr/share`: the session bus of every account finds the daemon of the keyring and
the prompter of gcr 3, through which the keyring and a pinentry of GNOME request a passphrase. The
SSH agent of gcr 4 is a service of every account. It wraps the `ssh-agent` of OpenSSH, requests
the passphrase of a key through gcr and keeps it in the keyring, and responds on the socket
`$XDG_RUNTIME_DIR/gcr/ssh`, in a directory only the account reads.

`/usr/bin/gnome-keyring-daemon` is the wrapper of the platform with `cap_ipc_lock`, so the
daemon locks its memory when it is started through `PATH`.
