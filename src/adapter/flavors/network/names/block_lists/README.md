# Block lists

The port `flavors.(flavor).network.names.block_lists`, an `Option`: the lists of names the flavor
refuses to resolve, so no program of the flavor reaches a host they name. Its setting `categories`
names the lists by what their names serve, among `advertising`, `fake_news`, `gambling`,
`pornography` and `social_media`, and is `advertising` alone unless it names others. An adapter
refuses every name of its lists before any nameserver of `flavors.(flavor).network.names.resolution`
is queried, so the lists apply whatever nameservers the flavor reaches.
