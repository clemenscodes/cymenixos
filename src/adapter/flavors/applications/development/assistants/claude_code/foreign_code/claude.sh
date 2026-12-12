export SHELL=@shell@
export CLAUDE_CONFIG_DIR="$HOME/.config/claude@account@"
export CLAUDE_PEON_DIR="$HOME/.config/claude@account@/hooks/peon-ping"
exec "@claude_code@" @arguments@--mcp-config=@servers@ "$@"
