# Storage

The storage on Linux: `persisted_directory` is the persisted directory of `src/core/storage` with
its `mode`, `0755` unless it states another, and `persisted_file` is the persisted file with the
`mode` of the `directory` that contains it, `0755` by default. The modes of POSIX are the knowledge of
Linux, so the core states none.
