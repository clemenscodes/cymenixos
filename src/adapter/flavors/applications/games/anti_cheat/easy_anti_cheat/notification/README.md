# Notification

The library `libsystemd.so.0` of the repository `runit-socket-activation`, built from `source`: the
three functions the program of Epic calls from the library it links under that name, with no code
of systemd. The library has that name and the version `LIBSYSTEMD_209` of the file `symbols.map` of
the repository only because the program of Epic requests exactly that file and those versions. It
is in the store alone, never below `/usr/lib`, and only the service of `easy_anti_cheat` names it in
`LD_LIBRARY_PATH`, so no other program of the machine loads it.

- `sd_listen_fds` returns the count in `LISTEN_FDS` where `LISTEN_PID` is the identifier of the
  calling process, and zero otherwise. It marks every received descriptor, from the descriptor 3
  on, to close on `exec`.
- `sd_notify` sends its state as one datagram to the socket `NOTIFY_SOCKET` names, a path or an
  abstract name that starts with `@`, and returns zero where no such socket is named.
- `sd_is_socket_unix` reports whether a descriptor is a socket of the family `AF_UNIX`, of the
  type, the state of listening and the path or the abstract name it is asked about.

The derivation builds the static archive of the crate `notification_presentation_shared_library`
and links it into `lib/libsystemd.so.0` with that name as its soname and the version script of the
repository, since Cargo cannot link a library under a version script of its own. The repository
checks every case of the library through the linked file itself.
