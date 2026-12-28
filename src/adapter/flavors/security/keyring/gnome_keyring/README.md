# GNOME Keyring

The adapter `gnome_keyring` of the port `flavors.(flavor).security.keyring`: the secret service of
GNOME. It offers in the channel `authentication` of the interface `linux`, for every service whose
purpose the `purposes` of the port name, a participant of the kind `keyring` in each of the three phases, so the stack unlocks the keyring
with the password of the account at the login, starts its daemon when the session opens, and
renews the keyring when the password changes. Every participant offers one module, for the
interface `pam`: `pam_gnome_keyring` of its package, which takes the password without an argument
in the phase `authentication`, the new password with `use_authtok` in the phase
`credential_change` and starts the daemon with `auto_start` in the phase `session`. A stack of
another interface refuses them.

The package and the two versions of gcr are programs of the generation, so their D-Bus service
files appear at `/usr/share`: the session bus of every account finds the daemon of the keyring and
the prompter of gcr 3, through which the keyring and a pinentry of GNOME request a passphrase.

The SSH agent of gcr 4 wraps the `ssh-agent` of OpenSSH, requests the passphrase of a key through
gcr and retains it in the keyring, and responds on the socket `$XDG_RUNTIME_DIR/gcr/ssh`, in a
directory only the account reads. Its setting `ssh_agent` states whether it runs: `true`, by
default, makes it a service of every account, and `false` starts it nowhere, so the key agent of
an account serves SSH alone.

A login without a password, such as the automatic login of a display manager, leaves the keyring
locked. Its setting `passwords` maps an account to the secret of its login password beside the
setting, such as `passwords.alice = ./login_password;`, none by default. The adapter depends on
the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`, and offers each
as the secret `gnome_keyring/login_password` of that account, owned by it, in the channel
`secrets`. It reads the path of that secret from the publication of the adapter of the secrets that
claims it, and a secret no adapter claims, or more than one, is an error at its setting. Where an
account is unlocked, every graphical session runs the service `gnome_keyring_unlocking`: in an
account whose written password is readable it replaces the daemon of the session with `gnome-keyring-daemon --foreground --replace
--unlock --components=secrets`, which reads the password from that file and so unlocks the
keyring, and in every other account it waits without doing anything, so the daemon the stack
started stays.

`/usr/bin/gnome-keyring-daemon` is the wrapper of the platform with `cap_ipc_lock`, so the
daemon locks its memory when it is started through `PATH`.

It offers the `protocol` `secret_service` in the channel `keyring` of the interface `linux`, since
the daemon serves the Secret Service of freedesktop.org on the session bus of every account, which
libsecret speaks.

It requires a selected adapter that reads its channel `authentication`, so a flavor with the
keyring and without an authentication stack is an error at
`flavors.<flavor>.security.keyring.adapters.gnome_keyring.realization.authentication`. It offers
its agent of SSH and the unlocking in the channel `account_services`, the passwords of the unlocking
in the channel `secrets` and its programs in the channel `root`.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.
