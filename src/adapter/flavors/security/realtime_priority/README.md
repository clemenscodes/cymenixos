# Realtime priority

The port `flavors.(flavor).security.realtime_priority`, an `Option`: the realtime priority that a
thread of a program of an account receives once it requests it, such as the thread of an audio
server that must never wait, within bounds that retain the machine responsive. Its `ceiling` is the
highest realtime priority a thread receives, 20 by default, and its `time_bound` the longest a
thread runs at that priority without a call that blocks, a `duration` of 200 milliseconds by
default. Its interface offers both to every port that depends on it, so a program, such as the
audio server of a session, requests no more than the flavor grants and reaches its realtime
scheduling through this port alone.
