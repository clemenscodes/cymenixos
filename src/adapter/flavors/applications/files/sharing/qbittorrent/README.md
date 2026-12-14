# qBittorrent

The adapter `qbittorrent` of the port `flavors.(flavor).applications.files.sharing`: the `package`
of its settings, qBittorrent, a client of BitTorrent, by default, in the home of its user. Its
interface names the command `qbittorrent` and the media types it opens, a file of torrents,
`application/x-bittorrent`, and a magnet link, `x-scheme-handler/magnet`, so the associations of
the account open both in it.

`.config/qBittorrent`, its settings, and `.local/share/qBittorrent`, the state of every torrent it
shares, persist on a machine whose root is erased at every start, so a torrent survives a start.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry,
`org.qbittorrent.qBittorrent.desktop`, in the channel `applications`, beside its command.
