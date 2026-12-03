#!/bin/bash
set -e
trap 'echo "error: probe: replacement_check.sh:$LINENO: $BASH_COMMAND"' ERR
export PATH=/usr/bin
test "$(cat /etc/hostname)" = cymenixos
test ! -e /run/runit/service/rollback_witness
echo "probe: /etc/hostname replaced, service link of generation 1 removed"
