# Mullvad

The adapter `mullvad` of the port `flavors.(flavor).network.virtual_private_network`: the
daemon of Mullvad as the service `mullvad_daemon`, and the service `mullvad_setup`, which waits
for the daemon, logs in with the account in the file `account_file` names unless the daemon
already knows that account, switches on auto-connect, keeps the local network reachable where
`local_network` is `access` and blocks it where it is `isolation`, as by default, blocks the kinds
of content that `blocked_content` names in the DNS of Mullvad, among `advertisements`,
`trackers`, `malware`, `gambling`, `adult_content` and `social_media`, and reconnects once, as the daemon does
not reconnect after a suspend by itself. It then rests, so the service manager does not restart
it. A second login would register the machine as a further device of the account, so the setup
compares the account number the daemon reports with the one of the file first.

Where the machine has a name resolution, its program `resolvconf` is on the path of the daemon,
and the daemon hands it the nameserver of the tunnel as the record
`wg0-mullvad.mullvad`. The activation creates the directories of the daemon, among them its cache
of relays, loads the module `tun`, and installs `mullvad-exclude` as a privileged program. A
`graphical_package` of the settings joins the programs of the generation.
