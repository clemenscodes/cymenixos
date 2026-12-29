# Firmware updates

fwupd creates an account for its refresh service, and its own polkit policy refuses that account,
because it has no active session. The module adds a rule that permits it.
