# lighting_infrastructure_state_store_json_file

The adapter of the port `state_store` that retains the state of the lighting in
`lighting/state.json` below the state directory of the account, `$XDG_STATE_HOME` or
`$HOME/.local/state`: its `appearance` and its `brightness_percent`. A missing file is the state
of a lighting that was never switched, illumination at full brightness, and every write replaces
the file whole.
