
# A new graphical terminal attaches the running session as it is,
# without a workspace of its own. Without a running server `herdr`
# starts one.
if [[ -z "$HERDR_PANE_ID" ]] && [[ -n "$DISPLAY" || -n "$WAYLAND_DISPLAY" ]]; then
  exec herdr
fi
