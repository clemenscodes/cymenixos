f=$HOME/.config/Claude@account@/claude_desktop_config.json
mkdir -p "$(dirname "$f")"
[ -s "$f" ] || echo '{}' > "$f"
@jq@ --slurpfile s @servers@ '.mcpServers = $s[0]' "$f" > "$f.tmp"
mv "$f.tmp" "$f"
