# Security

The structures of the security of a flavor, which the ports below `flavors.(flavor).security`
receive.

`authentication.work` is what the stack of authentication receives:

- `services`, every `authentication.service`, a program that authenticates an account, such as a
  login on a terminal or a greeter. A service states its `name`; its `session`, `login` where it
  opens a login session, or nothing where it does not; its `login_record`, `retention` where it
  keeps the record of the last login of every account and `omission` where it does not; its
  `machine_authority`, `passage` where a caller with the authority of the machine passes it without
  a password; its `empty_password`, `acceptance`
  or `refusal`; its `factor_combination`, `alternative` by default, where a factor that applies to
  it suffices in place of the password, or `conjunction`, where it requires every factor that
  applies to it and the password; and its `admission`, whose `rule` is `password` by default, the check of the
  password and the factors before it, `refusal`, which refuses every account, or `passage`,
  which passes the `accounts` it names without a password, or every account of a person where it
  names none, such as a greeter or an automatic login; which identifiers belong to a person is
  knowledge of the platform.
- `factors`, every `authentication.factor`, a factor that suffices to authenticate an account in
  place of its password, such as a hardware key, and that comes before the password: its `kind`,
  the settings of its kind below `kinds`, the `services` it applies to, all of them where it names
  none, and its `position` among the factors. The kinds are `u2f`, a key that proves an identity
  by touch, whose settings name the `key_file` that maps every account to its keys, its `cue`,
  `omission` by default or `display`, which shows a request to touch the key, its `verification`,
  whose `pin` and `user` are each a `requirement`, an `omission` or none, which leaves the choice
  to the key, its `origin`, none by default, which leaves the origin of the host, and its
  `unregistered_account`, `refusal` by default or `passage`, which lets an account without a
  registered key pass this factor; and `yubico_otp`, a YubiKey, whose `mode` is `client`, where
  the service of Yubico checks a password valid for a single login, or `challenge_response`,
  where the key responds to a challenge. A client states its `client`, the `identifier` of its
  client of the service of Yubico, the `key_file` that maps every account to the identifiers of
  its keys, and the `servers` it asks, those of Yubico where it names none; a challenge response
  states no client.
- `participants`, every `authentication.participant`, which takes part in the services it applies
  to without deciding them, after the password: its `kind`, the settings of its kind below
  `kinds`, its `phase` where its kind takes part in several, and its `services`, all of them where
  it names none. The kinds are `keyring`, the store of the credentials of an account, which
  states its phase, `authentication`, where it receives the password, `credential_change`, where
  it follows a change of the password, or `session`, where it joins every login session;
  `runtime_directory`, the runtime directory of every account while it has a login session,
  which joins every login session; `session_environment`, variables that a login session receives
  after its registration with the login, whose settings name the `file` that states them; and
  `session_registration`, the registration of every login session
  with the login of the machine, which every other participant of the session follows. A
  participant of a kind that joins the session alone states no phase.

A factor or a participant states the settings of its kind and of no other kind, and a participant
states its phase exactly where its kind takes part in several; the specifications of the structures
refuse every other value with a `variant_field_absence` or a `variant_field_excess` at the path of the
field.
