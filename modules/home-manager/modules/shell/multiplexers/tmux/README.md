# tmux

- `tls` lists the sessions with program and directory, and `tma <name>` attaches one. It does not
  detach other clients, because that would close the terminal of the desktop.
- A terminal outside of tmux attaches a session at its start.
- The prefix is Alt+Escape, and Ctrl+b is a second one for phones.
- `extended-keys` removes the delay of input in Neovim and lets it recognize every combination of
  keys. `allow-passthrough` lets Yazi show images in the terminal.
- Ctrl+L and Ctrl+O go to the pane, for the shell and for Yazi.
- Without the prefix, Alt with hjkl changes the pane and with HJKL its size, z enlarges it, q closes
  it, s shows the sessions and e starts the copy mode.
