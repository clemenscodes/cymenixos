# Security

The structures of the security of a flavor, which the adapters of the ports below
`flavors.(flavor).security` read. They name no tool and no interface of a module: how a stack
realizes them is knowledge of its adapter and of the adapters that offer to it.

`authentication.purpose` is what a service authenticates for: `console_login`, a login on a
terminal of the machine; `display_login`, a login through a display manager or its greeter;
`remote_login`, a login over the network; `screen_unlock`, the
unlock of a locked session; `elevation`, an act with the authority of another account, such as
root; `confirmation`, the confirmation of an action a service requests, such as one of the
authorization; and `account_change`, a change of the password or the details of an account.

`authentication.work` is what the stack of authentication receives:

- `services`, every `authentication.service`, a program that authenticates an account, such as a
  login on a terminal or a greeter. A service states its `name`, the name its program requests the
  stack by; its `purpose`, none by default; its `session`, `login` where it opens a login session,
  or nothing where it does not; its `login_record`, true where it retains the record of the
  last login of every account and false, the default, where it does not; its `machine_authority`,
  `passage` where a caller with the authority of the machine passes it without a password; its
  `empty_password`, true where it accepts one and false by default; its `factor_combination`, `alternative` by default,
  where a factor that applies to it suffices instead of the password, or `conjunction`, where it
  requires every factor that applies to it and the password; and its `admission`, whose `rule` is
  `password` by default, the check of the password and the factors before it, `refusal`, which
  refuses every account, or `passage`, which passes the `accounts` it names without a password,
  or every account of the machine where it names none, such as a greeter or an automatic login;
  which identifiers belong to an account is knowledge of the platform.
- `factors`, every `authentication.factor`, a factor that suffices to authenticate an account in
  location of its password, such as a hardware key, and that comes before the password, with the
  `purposes` of the services it applies to, every service where it names none.
- `participants`, every `authentication.participant`, which takes part in the services it applies
  to without deciding them, after the password: its `kind`, its `phase` where its kind takes part
  in several, and the `purposes` of the services it applies to, every service where it names none.
  The kinds are `keyring`, the store of the credentials of an account, which states its phase,
  `authentication`, where it receives the password, `credential_change`, where it follows a change
  of the password, or `session`, where it joins every login session; `runtime_directory`, the
  runtime directory of every account while it has a login session, which joins every login
  session; `session_environment`, variables that a login session receives after its registration
  with the login; and `session_registration`, the registration of every login session with the
  login of the machine, which every other participant of the session follows. A participant of a
  kind that joins the session alone states no phase.

A participant states its phase exactly where its kind takes part in several; the specification of
the structure refuses every other value with a `variant_field_absence` or a `variant_field_excess`
at the path of the field.
