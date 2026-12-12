# Security

The security on Linux, extending `src/core/security`. The stack of authentication on Linux loads a
module of PAM for every factor and every participant, and the module belongs to the tool of the
adapter that contributes it, never to the stack. So `authentication.factor` adds `module`, the
path of the module of PAM of the factor, such as `pam_u2f.so` of the package of the adapter of the
method `u2f`, and `authentication.participant` adds `module`, the path of the module of PAM of a
participant whose kind is the tool of its contributor: `keyring`, such as `pam_gnome_keyring.so`,
`runtime_directory` and `session_registration`. A participant of the kind `session_environment`
names no module, since its module, `pam_env`, is a part of the stack itself. A participant of a
kind with a module that names none is a `variant_field_absence`, and one of the kind
`session_environment` that names one a `variant_field_excess`, at the path of its `module`.

`authentication.work` is the work of the stack of the core with these factors and participants,
the reception of the port `flavors.(flavor).security.authentication.stack`.
