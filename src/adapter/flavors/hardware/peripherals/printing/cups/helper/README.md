# Helper

`cups-pk-helper`, patched so that its mechanism runs until its service ends it. Upstream, the
mechanism leaves the bus after 30 seconds without a call, since it expects the bus to start it
again for the next call. The bus of CymenixOS starts no service, so the service of the init runs
the mechanism, and upstream it would end every 30 seconds and runit would start it again. The
patch removes both calls that arm that timer, at the start and after every call.
