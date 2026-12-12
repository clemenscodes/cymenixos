# GNOME Keyring

The adapter `gnome_keyring` of the port `flavors.(flavor).security.keyring`: the secret service of
GNOME. It hands the stack of every service the `services` of the port name a participant of the
kind `keyring` in each of the three phases, so the stack unlocks the keyring with the password of
the account at the login, starts its daemon when the session opens, and renews the keyring when the
password changes. Every participant names `pam_gnome_keyring` of its package as its module.

The package and the two versions of gcr are programs of the generation, so their D-Bus service
files appear at `/usr/share`: the session bus of every account finds the daemon of the keyring and
the prompter of gcr 3, through which the keyring and a pinentry of GNOME request a passphrase.

The SSH agent of gcr 4 wraps the `ssh-agent` of OpenSSH, requests the passphrase of a key through
gcr and keeps it in the keyring, and responds on the socket `$XDG_RUNTIME_DIR/gcr/ssh`, in a
directory only the account reads. Its setting `ssh_agent` states whether it runs: `presence`, by
default, makes it a service of every account, and `absence` starts it nowhere, so the key agent of
an account serves SSH alone.

`/usr/bin/gnome-keyring-daemon` is the wrapper of the platform with `cap_ipc_lock`, so the
daemon locks its memory when it is started through `PATH`.

Its interface states the `protocol` `secret_service`, since the daemon serves the Secret Service of
freedesktop.org on the session bus of every account, which libsecret speaks.
