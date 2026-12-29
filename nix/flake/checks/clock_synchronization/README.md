# Clock synchronization

Starts a machine with the adapter `chrony` whose disk contains a record of the time that is later
than its clock, and refuses a start that does not restore the clock from it before the services.

A relay of WireGuard in a network namespace represents the provider of a tunnel, and the only
server of NTP answers beyond that tunnel. The relay drops a handshake that is not later than the
last one, which the check first shows for a clock that is years behind and for one that is a minute
behind. The restored clock must then open the tunnel, with a record that is as old as the interval
of the recording allows. In the opposite case, a restart at once, the restored clock is ahead by the
whole margin: the server sets it back, and the tunnel must stay open for more than three minutes,
the time after which WireGuard drops a session it could not renew.

Last, without any record, a server must set a clock that is years behind, and the clock of the
hardware must follow. The relay has then seen no handshake.

The daemon of Mullvad does not take part: the tunnel is the one of the kernel alone.
