# Resolution

The port `flavors.(flavor).network.names.resolution`, an `Option`: which nameservers
`/etc/resolv.conf` lists. Its setting `nameservers` states the nameservers of the flavor itself,
and its interface names `record_program`, the program that takes the nameservers of a network or a
tunnel as a record of their own.
