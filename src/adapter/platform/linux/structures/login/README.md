# Login

How an account logs in on Linux, extending the login of `src/core/login`: the `password_file` that
contains the hash of its password, such as a secret the machine decrypts, or none, which locks the
password, beside its `shell`. The port `system.users` states
the login of every account.
