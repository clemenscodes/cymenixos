# Environment

The probe of the environment of the machine of the check `machine`, with the account carol, whom
no session holds at the start. It waits until elogind answers, and runs every command of carol
through `runuser --login` inside a pseudo terminal of `script`, since `pam_elogind` registers a
session with a terminal alone and a session without one gets no runtime directory. Her machine home
places kitty with its socket of the machine and no agent of keys, she switches to a home of her own
without privilege through `cymenixos home switch`, which brings ripgrep and her agent of GnuPG into
her next session, rolls back with `cymenixos home roll-back`, and her next session has the machine
home again once her last session ended. The store of the machine takes writes in memory, so her
switch registers her home in it.
