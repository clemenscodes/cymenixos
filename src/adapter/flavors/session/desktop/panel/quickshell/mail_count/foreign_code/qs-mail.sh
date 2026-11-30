mailbox_directory="@mailbox_directory@"
unread=0
if [ -n "$mailbox_directory" ]; then
  if [ -d "$HOME/$mailbox_directory" ]; then
    unread="$(find "$HOME/$mailbox_directory" -path '*/[Ii][Nn][Bb][Oo][Xx]/new/*' -type f | wc --lines)"
  fi
fi
mail=""
if [ "$unread" != "0" ]; then
  mail="$unread 📬"
fi
echo "$mail"
echo ""
echo "mail"
