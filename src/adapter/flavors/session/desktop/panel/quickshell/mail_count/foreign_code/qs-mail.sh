state_directory="$XDG_RUNTIME_DIR/qs-mail"
mkdir --parents "$state_directory"
unread=0
announce_mail() {
  local summary="$1"
  local body="$2"
  if [ -n "$body" ]; then
    @sender@ "$summary" "$body"
  else
    @sender@ "$summary"
  fi
}
count_mailbox() {
  local mailbox_directory="$1"
  local summary="$2"
  local body="$3"
  local count=0
  if [ -d "$HOME/$mailbox_directory" ]; then
    count="$(find "$HOME/$mailbox_directory" -path '*/[Ii][Nn][Bb][Oo][Xx]/new/*' -type f | wc --lines)"
  fi
  unread=$((unread + count))
  if [ -n "$summary" ]; then
    local state_file
    state_file="$state_directory/$(printf '%s' "$mailbox_directory" | tr '/' '_')"
    if [ -f "$state_file" ]; then
      local previous
      previous="$(cat "$state_file")"
      if [ "$count" -gt "$previous" ]; then
        announce_mail "$summary" "$body"
      fi
    fi
    printf '%s\n' "$count" >"$state_file"
  fi
}
@mailbox_counts@
mail=""
if [ "$unread" != "0" ]; then
  mail="$unread 📬"
fi
echo "$mail"
echo ""
echo "mail"
