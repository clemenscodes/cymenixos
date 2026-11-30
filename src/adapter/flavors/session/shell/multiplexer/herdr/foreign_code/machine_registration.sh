herdr=@herdr@
for machine in @machines@; do
  if ! "$herdr" machine list 2>/dev/null | cut -f2 | grep -qx "$machine"; then
    "$herdr" machine add "$machine" --label "$machine" </dev/null \
      || echo "herdr: $machine not reachable, it is added on the next activation" >&2
  fi
done
