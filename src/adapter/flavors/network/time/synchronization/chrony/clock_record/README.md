# Clock record

The programs that let the clock survive a clock of the hardware that lost its time, such as after a
new coin cell. `clock-recording` writes the time to `/var/lib/clock/time` every 60 seconds and
flushes it to the disk. `clock-restoration` runs once in every start, before the first service, and
where the clock is behind that record it sets it to the record and 70 seconds more. A clock that is
not behind its record stays as it is, so an ordinary restart never moves it.

A peer of WireGuard drops a handshake whose timestamp is not later than the last one it saw of the
same key. A clock behind the last handshake therefore prevents the tunnel, and with it the
servers that would correct the clock. The last handshake before a loss of power can be later than
the record by the interval of the recording, so the margin exceeds that interval. The servers then
set the clock back by up to the margin. WireGuard renews a handshake after 120 seconds, so the margin
stays below that, and the renewal is later than the last handshake again.

The drift file of `chronyd` and its option `-s` do not suffice: `chronyd` writes that file once an
hour and only while a server answers.
