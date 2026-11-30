rec=false
if obs-cmd recording status-active >/dev/null 2>&1; then
  rec=true
fi
stream=false
if obs-cmd streaming status 2>/dev/null | grep -q 'Active: true'; then
  stream=true
fi
replay=false
if obs-cmd replay status 2>/dev/null | grep -q 'Replay Buffer is running'; then
  replay=true
fi
echo "rec=$rec stream=$stream replay=$replay"

