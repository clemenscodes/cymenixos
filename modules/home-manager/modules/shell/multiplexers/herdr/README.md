# herdr

- `herdr-ls` lists every pane of every session with its workspace, agent and directory. `tma <name>`
  attaches a session and creates an absent one.
- Panes inherit the environment of the server. A server started over ssh has no display, so the
  clipboard does not work, and `SSH_CONNECTION` makes Claude Code refuse images. A new shell in such a
  pane takes the display whose socket exists and the newest instance of Hyprland, and drops the
  variables of ssh.
- A new graphical terminal attaches the running session without a workspace of its own.
- The sidebar is hidden and alt+b shows it. alt+q closes a pane at once.
- The row of an agent begins with the workspace, because the narrow sidebar cuts it after the first
  entry.
- Every bind with the prefix also exists with Alt, except where Alt has a function of its own. The
  prefix ctrl+b is for phones. Alt+hjkl cycles through the panes, because the directional focus stops
  at the edge.
- `.config/herdr` persists the layout of the sessions and `.local/state/herdr` the machines.
- herdr has no setting for the division of the sidebar and stores it per client. Every switch removes
  that value, so the default of one half applies again after the next start of the client.
