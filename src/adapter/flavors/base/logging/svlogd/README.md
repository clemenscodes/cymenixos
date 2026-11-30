# Svlogd

The adapter `svlogd` of the port `flavors.(flavor).base.logging`: `svlogd` of runit. Its recorder
is `svlogd -tt`, which stamps every line with its time in UTC in a form people read and keeps the
log in the directory the init appends, where it writes the file `current` and rotates it by its
size. The log of every service lives below `/var/log`, which every machine has.
