export CHROME_DESKTOP='com.anthropic.Claude@account@.desktop'
export CLAUDE_USER_DATA_DIR="$HOME/.config/Claude@account@"
export CLAUDE_CONFIG_DIR="$HOME/.config/claude@account@"
export CLAUDE_CODE_LOCAL_BINARY='@claude@'
printf %s "@account@" > "$XDG_RUNTIME_DIR/claude-desktop-account" || true
@synchronization@ || true
exec "@claude_desktop@" "$@"
