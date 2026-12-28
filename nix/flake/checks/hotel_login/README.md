# Hotel login

Starts a machine with the adapter `mullvad` in lockdown within reach of a hotel, whose open network
`FLEMINGS` demands a login. Two simulated radios of `mac80211_hwsim` form the network: one belongs
to the machine, whose NetworkManager connects to it, the other to the namespace `hotel` with
hostapd, dnsmasq and the servers of `hotel_server.py`. The router redirects every request of a
stranger to the login page `secure.11os.com`, which is outside the local network and answers
through HTTPS alone. Before the login the hotel admits only its router, its name server and that
page, and after it the internet, but it always refuses the tunnel of Mullvad.

The daemon is built with the feature `api-override`, so a server of the hotel replaces the API
of Mullvad, and no check reaches Mullvad or an account.

Its `course` states what the person does:

- `window`: a program that `mullvad-exclude` starts, without the cache of the name service, opens the
  login page and logs in, while lockdown stays on. Mullvad then connects by itself, and the
  internet stays blocked outside the refused tunnel.
- `disconnection`: the person switches lockdown off and disconnects before the login. The internet
  opens after the login and stays open, since the setup of Mullvad undoes neither.

Both refuse a machine without lockdown before its first login, and a login page that opens outside
the window while lockdown is on.
