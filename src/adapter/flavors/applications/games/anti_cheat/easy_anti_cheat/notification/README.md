# Notification

The three functions the program of Epic calls from the library it links as `libsystemd.so.0`,
written for CymenixOS in `library.c`, with no code of systemd. The library has that name and
the version `LIBSYSTEMD_209` of `symbols.map` only because the program of Epic requests exactly
that file and those versions. It is in the store alone, never below `/usr/lib`, and only the
service of `easy_anti_cheat` names it in `LD_LIBRARY_PATH`, so no other program of the machine
loads it.

- `sd_listen_fds` returns the count in `LISTEN_FDS` where `LISTEN_PID` is the identifier of the
  calling process, and zero otherwise. It marks every received descriptor, from the descriptor 3
  on, to close on `exec`.
- `sd_notify` sends its state as one datagram to the socket `NOTIFY_SOCKET` names, a path or an
  abstract name that starts with `@`, and returns zero where no such socket is named.
- `sd_is_socket_unix` reports whether a descriptor is a socket of the family `AF_UNIX`, of the
  type, the state of listening and the path or the abstract name it is asked about.

Its build checks the library with `check.c`, linked against it: no descriptor without `LISTEN_PID`
or for another process, one for the calling process, the environment removed only on request, the
listener recognized by its type and its abstract name and refused for another, a closed descriptor
as an error, and no notification without `NOTIFY_SOCKET`. A library that fails any case is never
built.
