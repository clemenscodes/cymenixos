state_file="$HOME/.config/claude@account@/.claude.json"
@coreutils@/mkdir --parents "$(@coreutils@/dirname "$state_file")"
if [ -s "$state_file" ]; then
  state_theme=$(@jq@ --raw-output '.theme // ""' "$state_file")
  if [ "$state_theme" != @theme@ ]; then
    temporary_file=$(@coreutils@/mktemp "$state_file.XXXXXXXX")
    @jq@ --arg theme @theme@ '.theme = $theme' "$state_file" > "$temporary_file"
    @coreutils@/chmod --reference="$state_file" "$temporary_file"
    @coreutils@/chown --reference="$state_file" "$temporary_file"
    @coreutils@/mv --force "$temporary_file" "$state_file"
  fi
else
  temporary_file=$(@coreutils@/mktemp "$state_file.XXXXXXXX")
  @jq@ --null-input --arg theme @theme@ '{theme: $theme}' > "$temporary_file"
  @coreutils@/chmod 0600 "$temporary_file"
  @coreutils@/mv --force "$temporary_file" "$state_file"
fi
