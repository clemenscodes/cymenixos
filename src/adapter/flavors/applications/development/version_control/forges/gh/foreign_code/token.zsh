if [[ -r "@token_file@" ]]; then
  export GH_TOKEN="$(<"@token_file@")"
fi
