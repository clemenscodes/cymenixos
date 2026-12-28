# Linux PAM

The adapter `linux_pam` of the port `flavors.(flavor).security.authentication.stack`: a file
below `/etc/pam.d` for every service that authenticates, the services `other`, `su`, `runuser`,
`runuser-l`, `passwd`, `chsh` and `chfn` of the base of the platform among them, and the helper
`unix_chkpwd` as a privileged program at `/usr/bin/unix_chkpwd`, through which `pam_unix`
reads the shadow of the accounts. It offers these files, that program and the directories of the
login record as its realization in the channel `root` of the interface `linux`.

The service `other` is the stack PAM falls back to for a service without a file of its own,
and its admission is `refusal`. Of the services of the base, only `runuser-l` opens a login
session, as a login of the account it names with `runuser --login`, so the account services and
the registration with the login join it; every other one opens none.

Several instances may offer one service by its name in the channel `authentication`, such as the
lock screen of the desktop of every user: where they state it alike, it is one service with one
file, in the location of its first offer, and where they state it differently, the adapter yields the
error `offer_collision` at `services.<name>`, whose `providers` name the paths of both, and offers
nothing.

A service whose admission is `refusal` refuses every stage with `pam_deny`, after `pam_warn` leaves
a warning in the log. A service whose admission is `passage` passes the accounts it names through
`pam_succeed_if`, or every account from the identifier `ordinary_account.identifier.minimum` of
the port on, behind `pam_nologin`, with `pam_permit` instead of a password, checks the account
with `pam_unix`, refuses every change of a password and opens the session of every other service.
Every service whose admission is `password` receives the stack of the password: `pam_rootok` first
where root passes without its password, the check of the password with `pam_unix`, which accepts
an empty password only where the service accepts one, the change of a password with `pam_unix`,
which hashes it with the `password.hash.algorithm` of the port and accepts an empty old password
where the `password.emptiness` of the port is `true`, after `pam_pwquality` of libpwquality
checks the new password against the `password.quality` of the port where it states one, and in
the stage `session` the sessions of `pam_unix`, of `pam_env`, which gives every session the
variables of `/etc/environment` and of `/etc/security/pam_env.conf`, and of `pam_limits`, which
applies the `limits` of the settings in `/etc/security/limits.conf`, each a `domain`, the `kind` of
the limit, `soft_limit`, `hard_limit` or `soft_and_hard_limit`, its `item` and its `value`. A
service that opens a login session also sets the login identity of the account through
`pam_loginuid`. A service that retains the record of the last login writes it with `pam_lastlog2` of
util-linux into `/var/lib/lastlog`, a directory the activation creates, and `pam_lastlog2` shows
the last login unless the setting `login_record.display` of the adapter is false.

Where the port states a `lockout`, `pam_faillock` counts the wrong passwords of every service of
the password in `/var/run/faillock`: it refuses a locked account before the factors, records the
error where `pam_unix` refuses the password and clears the record once the account passes, with
its `attempts` as `deny`, its `interval` as `fail_interval` and its `duration` as `unlock_time`,
in seconds, so a duration that is no whole number of seconds is an error at its path. Where the
port states a `failure.delay`, `pam_faildelay` waits that long after a wrong password, and
`pam_unix` and `pam_faillock` wait no delay of their own.

It loads its modules through the interface `pam`. Every factor and every participant offers its
modules by the interface each serves, and the adapter loads the module of `pam` with the arguments
its provider rendered, so it knows no tool of another adapter and no setting of one. A factor or
a participant that offers no module of `pam` is a `type_mismatch` at its `modules`, below the path
of its provider, and the adapter then offers nothing. A participant of the kind
`session_environment` follows the registration with the login, so its values may name the
variables the registration set, such as `XDG_RUNTIME_DIR`.

A factor or a participant applies to every service whose purpose its `purposes` name, or to every
service where they name none, so one that names purposes leaves out a service without a purpose,
such as `other`. Of the services of the base, `su`, `runuser` and `runuser-l` serve the purpose
`elevation`, and `passwd`, `chsh` and `chfn` the purpose `account_change`.

Every factor it receives is a module of the stage `auth` with the control `sufficient` in the
stack of every service it applies to, in the order the factors arrive, after `pam_rootok` and
before the check of the password, so root passes before a hardware key is requested, and a hardware
key that suffices comes before the password. Every participant is an optional module of its phase,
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

It reads the services, the factors and the participants the selected adapters offer in the channel
`authentication` of the interface `linux`.
