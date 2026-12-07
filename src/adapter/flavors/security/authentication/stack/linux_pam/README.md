# Linux PAM

The adapter `linux_pam` of the port `flavors.(flavor).security.authentication.stack`: a file
below `/etc/pam.d` for every service that authenticates, the services `other`, `su`, `runuser`,
`runuser-l`, `passwd`, `chsh` and `chfn` of the base of the platform among them, and the helper
`unix_chkpwd` as a privileged program at `/usr/bin/unix_chkpwd`, through which `pam_unix`
reads the shadow of the accounts.

The service `other` is the stack PAM falls back to for a service without a file of its own,
and its admission is `refusal`. Of the services of the base, only `runuser-l` opens a login
session, as a login of the account it names with `runuser --login`, so the account services and
the registration with the login join it; every other one opens none.

Several instances may contribute one service by its name, such as the lock screen of the desktop
of every user: where they state it alike, it is one service with one file, in the place of its
first contribution, and where they state it differently, the adapter yields the error
`contribution_collision` at `services.<name>`, which names the paths of both contributors, and
contributes nothing.

A service whose admission is `refusal` refuses every stage with `pam_deny`, after `pam_warn` leaves
a warning in the log. A service whose admission is `passage` passes the accounts it names through
`pam_succeed_if`, or every account from identifier 1000 on, behind `pam_nologin`, with `pam_permit`
in place of a password, checks the account with `pam_unix`, refuses every change of a password and
opens the session of every other service. Every service whose admission is `password` receives the
stack of the password: `pam_rootok` first where root passes without its password, the check of the
password with `pam_unix`, which accepts an empty password only where the service accepts one, and
in the stage `session` the sessions of `pam_unix`, of `pam_env`, which gives every session the
variables of `/etc/environment` and of `/etc/security/pam_env.conf`, and of `pam_limits`, which
applies the `limits` of the settings in `/etc/security/limits.conf`, each a `domain`, the `kind` of
the limit, `soft_limit`, `hard_limit` or `soft_and_hard_limit`, its `item` and its `value`. A
service that opens a login session also sets the login identity of the account through
`pam_loginuid`. A service that keeps the record of the last login writes it with `pam_lastlog2` of
util-linux into `/var/lib/lastlog`, a directory the activation creates.

The adapter chooses the module of every kind of a factor and of a participant and its arguments
itself, each from a package of its own: a factor of the kind `u2f` is `pam_u2f`, which reads the
`key_file` of its settings and requests a touch, and one of the kind `yubico_otp` is `pam_yubico`
in the `mode` of its settings, `client` with the `identifiers` it names or `challenge-response`.
A participant of the kind `keyring` is `pam_gnome_keyring`, which takes the password in the stage
`auth`, the new password with `use_authtok` in the stage `password` and starts its daemon with
`auto_start` in the stage `session`; one of the kind `account_services` is `pam_turnstile`; one of
the kind `session_environment` is `pam_env` with the `file` of its settings as its `conffile` and
no `/etc/environment`, after the registration with the login, so its values may name the variables
the registration set, such as `XDG_RUNTIME_DIR`; and
one of the kind `session_registration` is `pam_elogind`.

Every factor it receives is a module of the stage `auth` with the control `sufficient` in the
stack of every service it applies to, in the order of its position, after `pam_rootok` and before
the check of the password, so root passes before a hardware key is requested, and a hardware key
that suffices comes before the password. Every participant is an optional module of its phase,
`auth` for `authentication`, `password` for `credential_change` and `session` for `session` or for
a participant that states no phase, in the stack of every service it applies to, after everything
else of that stage. The registrations with the session come first, in
the order they arrive, and every other participant after them in the order it arrives, so a keyring
that follows the login comes after every other participant, and a participant of the session finds
the session the login of the machine has opened. A participant of the session joins only a service
that opens a login session.

No module of the stack reads a variable of a home: the variables of the sessions of a user come
from the current generation of the home of the user, which the login shell of the user reads with
its own rights. No option deprecated since Linux-PAM 1.5.0, such as `user_readenv` or
`user_envfile`, is used.

The service its settings name as the `daemon_service` of every participant of the kind
`account_services` receives a stack of its own, the session the daemon of the account services
opens for every account it serves: `pam_rootok`, so only the authority of the machine passes,
then in the stage `session` the variables of `pam_env`, `pam_turnstile` with the argument
`turnstiled`, the mark of the session of its daemon, and the limits of `pam_limits`. No other
participant and no registration joins it, since it opens no login session.
