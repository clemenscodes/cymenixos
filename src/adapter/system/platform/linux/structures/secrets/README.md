# Secrets

The secrets on Linux: `offer` is the `offer` of `src/core/secrets` with its `mode`, `0400` unless
it states another, so only its owner reads the file it lands in; the modes of POSIX are the
knowledge of Linux, so the core states none. An adapter that needs a secret of
the machine offers it in the channel `secrets` of the interface `linux`, and one of an account in the
`secrets` of the channel `home`.
