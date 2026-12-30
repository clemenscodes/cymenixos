# Key enrollment

Runs `key-enrollment` in virtual machines with a TPM of `swtpm` and a firmware OVMF that accepts a `PK` only with the
signature of its own key, the build option `PcdRequireSelfSignedPk`. The network card brings a driver in its option
ROM, as a graphics card does.

The program refuses to write while `db` lacks that driver, and names its digest. With the digest it writes the keys,
Secure Boot is active at the next start, the signed loader starts, and a loader with another signature does not. It
also refuses a loader that no key of `db` signed and a firmware that restores the keys of its vendor. An update of `PK` by
another key leaves Setup Mode on, and the next run completes the keys.

The program of the module Fortnite around it restarts the machine once after the write, and the firmware then starts the
entry `BootED00` with Secure Boot active, where the program writes nothing and restarts nothing. A firmware that
states the end of Setup Mode only after the restart gets the same single restart. It states its reason and
does not restart where `db` lacks a driver, the mark of an earlier restart exists or the firmware has no such entry.
