# Desktop

The desktops of Linux. `control_protocols` names the protocols over which a role of the desktop
controls the compositor of the session and follows its state, such as the workspaces a panel
shows: `hyprland_socket`, the sockets of Hyprland, whose requests and events the module
`Quickshell.Hyprland` speaks. A role whose program speaks one offers it in the `control_protocols`
of the channel `desktop`, since a role that offers in that channel never reads the interface of the
desktop without a cycle of the assembly.

`control_protocol_errors` receives the `control_protocol` the compositor of a desktop serves and
the `requirements` its roles offer, and returns a `type_mismatch` at `control_protocol` for every
required protocol that differs from it, once each, so every adapter of the desktop refuses a role
that cannot reach its compositor, whatever program fills either side. No port knows a control
protocol: only an adapter that states `kernel_interfaces = [ "linux" ]` names one.
