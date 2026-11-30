account=$(cat "$XDG_RUNTIME_DIR/claude-desktop-account" 2>/dev/null)
case "$account" in
@cases@
*) exec @launcher@ "$@" ;;
esac
