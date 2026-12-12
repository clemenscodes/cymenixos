      if ! obs-cmd recording status-active >/dev/null 2>&1; then
        obs-cmd recording start 2>/dev/null || true
      fi
