# Sharing

The port `flavors.(flavor).applications.files.sharing`, an `Option`: the programs with which a
account shares files from peer to peer, such as a client of BitTorrent, side by side as a list of
adapters. It is a role, so its node in a flavor is the value for every user, and
`preferences.(user).applications.files.sharing` states the programs of one user, such as
`adapter = [ "qbittorrent" ];`.

The interface of every adapter is the `interface` of `core.applications`, an `application` with its
command and the media types it opens, such as a file of torrents or a magnet link, so the
associations of the account open them in it. An adapter for Linux offers its desktop entry in the
channel `applications`, beside its command. The port depends on no port and states no setting.
