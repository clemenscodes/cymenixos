# Environment

The probe of the environment of the machine of the check `machine`, with the account carol, who
has no session at the start. It waits until elogind answers, and runs every command of carol
through `runuser --login` inside a pseudo terminal of `script`, since `pam_elogind` registers a
session with a terminal alone and a session without one gets no runtime directory. Her home, the
home of the machine, places kitty with its socket of the machine and no agent of keys.
