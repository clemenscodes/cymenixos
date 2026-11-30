set -eu
jq=@jq@
src=@superpowers@
name=superpowers
version=$($jq -r .version $src/.claude-plugin/plugin.json)
id=$name@local-desktop-app-uploads
now=$(@date@ -u +%Y-%m-%dT%H:%M:%S.000Z)
update() {
  [ -s "$1" ] || echo '{}' > "$1"
  $jq "${@:2}" "$1" > "$1.tmp"
  mv "$1.tmp" "$1"
}
for org in "$CLAUDE_USER_DATA_DIR"/local-agent-mode-sessions/*-*-*-*-*/*-*-*-*-*/; do
  [ -d "$org" ] || continue
  org=${org%/}
  plugins=$org/cowork_plugins
  market=$plugins/marketplaces/local-desktop-app-uploads
  dest=$market/$name
  if [ "$(cat "$dest/.nix-source" 2>/dev/null)" != "$src" ]; then
    mkdir -p "$market/.claude-plugin"
    rm -rf "$dest"
    cp -r --no-preserve=mode,ownership "$src" "$dest"
    chmod +x "$dest"/hooks/session-start "$dest"/hooks/run-hook.cmd
    echo "$src" > "$dest/.nix-source"
  fi
  update "$market/.claude-plugin/marketplace.json" \
    --arg name "$name" --arg version "$version" '
      {name: "local-desktop-app-uploads", version: "1.0.0",
       description: "Locally uploaded plugins via Claude Desktop app",
       owner: {name: "Local User"}, plugins: []} + .
      | .plugins = [.plugins[] | select(.name != $name)]
        + [{name: $name, version: $version, source: ("./" + $name)}]'
  update "$plugins/known_marketplaces.json" --arg path "$market" --arg now "$now" '
    .["local-desktop-app-uploads"] = {source: {source: "directory", path: $path},
      installLocation: $path, lastUpdated: $now}'
  update "$plugins/installed_plugins.json" \
    --arg id "$id" --arg path "$dest" --arg version "$version" --arg now "$now" '
      .version = 2
      | .plugins[$id] = [{scope: "user", installPath: $path, version: $version,
          installedAt: (.plugins[$id][0].installedAt // $now), lastUpdated: $now}]'
  update "$org/cowork_settings.json" --arg id "$id" '.enabledPlugins[$id] = true'
done
