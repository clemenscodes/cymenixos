# Attach a session by name, e.g. `tma work`; without a name attach the
# default session. Unlike `tmux attach`, herdr creates a missing session.
tma() {
  if (( $# )); then
    herdr session attach "$1"
  else
    herdr
  fi
}

# Panes inherit the environment of the herdr server, not of the
# window they show in. A server started over ssh has no display, so
# nothing in its panes reaches the clipboard, pasting images included,
# and its SSH_CONNECTION makes Claude Code refuse images outright.
# Such a pane takes the display whose socket is there and drops the
# traces of that ssh session.
if [[ -n "$HERDR_PANE_ID" && -z "$WAYLAND_DISPLAY" ]]; then
  for socket in "$XDG_RUNTIME_DIR"/wayland-<->(N=); do
    export WAYLAND_DISPLAY=$socket:t
    unset SSH_CONNECTION SSH_CLIENT SSH_TTY
    break
  done
  for socket in /tmp/.X11-unix/X<->(N=); do
    export DISPLAY=:${socket:t:s/X/}
    break
  done
fi

# A new graphical terminal attaches the running session. When the
# session already runs, it gets a workspace of its own in the
# directory it opened in, like alt+enter, shown only in this window;
# the other windows keep what they show. Without a running server
# plain `herdr` starts one.
if [[ -z "$HERDR_PANE_ID" ]] && [[ -n "$DISPLAY" || -n "$WAYLAND_DISPLAY" ]]; then
  if herdr status server 2>/dev/null | grep -q '^status: running$'; then
    HERDR_ATTACH_TAB=$(herdr workspace create --cwd "$PWD" --no-focus | @jq@ -r '.result.tab.tab_id') exec herdr
  fi
  exec herdr
fi
