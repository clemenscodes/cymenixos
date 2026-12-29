# SSH

- `/etc/ssh` is no bind mount, because one would hide the files that NixOS writes there, and sshd would
  find no configuration on a fresh installation. `hostKeys` names the persistent path itself.
- tmpfiles corrects the mode of `/etc/ssh`, because a former mount created it with 0700 and sshd then
  cannot read `authorized_keys.d` as the user.
- `moduliFile` contains only groups of at least 3071 bits for the key exchange.
