      if ! obs-cmd replay status 2>/dev/null | grep -q 'Replay Buffer is running'; then
        obs-cmd replay start 2>/dev/null || true
      fi
