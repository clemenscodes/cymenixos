token="$(<@token_file@)"
export CLAUDE_CODE_OAUTH_TOKEN="$token"
exec claude "$@"
