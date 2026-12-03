endpoints="$HOME/.local/state/herdr/client/endpoints.json"
mkdir --parents "$(dirname "$endpoints")"
if [ ! -s "$endpoints" ]; then
  printf '{"version":1,"ssh":[]}\n' > "$endpoints"
fi
for machine in @machines@; do
  if ! jq --exit-status --arg target "$machine" \
    'any(.ssh[]; .target == $target)' "$endpoints" > /dev/null; then
    identifier=$(od --address-radix n --read-bytes 16 --format x1 /dev/urandom | tr --delete ' \n')
    jq --arg target "$machine" --arg identifier "$identifier" \
      '.ssh += [{id: $identifier, label: $target, target: $target, session: "default", enabled: true}]' \
      "$endpoints" > "$endpoints.next"
    mv "$endpoints.next" "$endpoints"
  fi
done
