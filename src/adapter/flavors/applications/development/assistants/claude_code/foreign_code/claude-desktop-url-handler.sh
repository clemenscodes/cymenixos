account_file="${XDG_RUNTIME_DIR:-}/claude-desktop-account"
account=""
if [ -f "$account_file" ]; then
  account=$(cat "$account_file")
fi
case "$account" in
@cases@
*) exec @launcher@ "$@" ;;
esac
