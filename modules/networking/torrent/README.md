# Mullvad

- `nameservers` begins with public servers. Those of Mullvad answer only through the tunnel, and glibc
  asks only the first three, so without the tunnel every request would time out. While connected,
  Mullvad adds its own server in front, so its filters still apply.
- `/var/cache/mullvad-vpn` persists the list of relays. Without it the daemon finds no relay after a
  start, blocks the network and cannot fetch the list.
- `services.mullvad-vpn.package` is the daemon with its command line, and `gui.enable` adds the
  graphical client. An assertion of NixOS refuses the graphical package there.
- The service logs in only when no account is logged in, because each login registers another device.
- The local network remains reachable, for ssh, Sunshine and herdr. This is off by default.
- After suspend the daemon does not connect again by itself, so the service disconnects and connects.
