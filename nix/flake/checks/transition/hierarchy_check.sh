#!/bin/bash
set -e
trap 'echo "[TRANSITION] the check failed at line $LINENO: $BASH_COMMAND"' ERR
export PATH=/usr/bin
test "$(readlink /bin)" = usr/bin
test "$(readlink /lib64)" = usr/lib
test -d /usr/bin -a ! -L /usr/bin
ldconfig -p | grep --quiet ' => /usr/lib/libc.so.6'
@foreign_program@/bin/foreign
test -f /etc/hostname -a ! -L /etc/hostname
echo edited > /etc/hostname
echo "[TRANSITION] the file hierarchy of generation 1 is in place, and root edited /etc/hostname"
