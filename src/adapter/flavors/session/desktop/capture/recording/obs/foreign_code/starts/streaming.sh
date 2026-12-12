      if ! obs-cmd streaming status 2>/dev/null | grep -q 'Active: true'; then
        obs-cmd streaming start 2>/dev/null || true
      fi
