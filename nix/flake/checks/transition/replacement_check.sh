#!/bin/bash
set -e
trap 'echo "[TRANSITION] the check failed at line $LINENO: $BASH_COMMAND"' ERR
export PATH=/usr/bin
test "$(cat /etc/hostname)" = cymenixos
test ! -e /run/runit/service/rollback_witness
echo "[TRANSITION] the switch replaced the edited /etc/hostname and removed the link of a service of generation 1"
