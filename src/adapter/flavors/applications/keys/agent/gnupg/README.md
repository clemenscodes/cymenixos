# GnuPG

The adapter `gnupg` of the port `flavors.(flavor).applications.keys.agent`: GnuPG among the
programs of the user, its agent as a service of the user, and its
directory `.gnupg`, which the user alone reads and the machine keeps across starts.
`.gnupg/gpg-agent.conf`, from `foreign_code/gpg-agent.conf`, names the program of the setting
`passphrase.prompt`, `pinentry-curses` by default, which requests the passphrase of a key, and
`.gnupg/scdaemon.conf` states the options of the setting `smart_card.options`, `disable-ccid` and
`pcsc-shared` by default, so the daemon of the smart cards reaches a card through pcscd and shares
it with other programs. Every interactive zsh of the user runs `foreign_code/initialization.zsh`,
which sets `GPG_TTY` to its terminal, where the prompt requests the passphrase.

A program of the user such as `gpg` starts an agent of its own where none responds, as while the
service restarts, and that agent would keep the socket, so the service would end at every start
with `a gpg-agent is already running`. The service therefore first ends every agent that responds
with `gpgconf --kill gpg-agent` and waits until none responds, so the agent of the service is the
only one. `gpg-agent --daemon` always forks, and its first process ends at once, so a supervisor would start
it again and again while the agent of the first start keeps the socket. The service therefore runs
`gpg-agent` with a program, `gpg-agent-anchor`, which waits: its first process becomes that program,
which the supervisor keeps, and the agent runs as its child, so exactly one agent runs, the one of
the service. The agent would notice the end of that program only within four seconds, so the
program ends the agent itself with `gpgconf --kill gpg-agent` and its own `sleep` once the
supervisor stops it, so a session that ends leaves no process of the agent behind. The agent ignores what happens to
its socket, so it keeps running where another program, such as the detector of the touch of a
YubiKey, moves the socket aside and listens in its place.

The agent starts with the first login, before any graphical session, so a prompt that
`pinentry-gnome3` draws in the session would find neither its display nor its bus, and a request
without a terminal of its own, such as a signature through an agent forwarded to another machine,
would end with an error. Once the graphical session of the user runs, the service
`gpg_agent_session` therefore hands the agent the environment of that session through
`updatestartuptty`, without a terminal, so the prompt of such a request appears in the session. It
then rests, so the supervisor does not start it again.

The agent signs with a key of a card only once it knows the stub of that key in
`.gnupg/private-keys-v1.d`, which `gpg --card-status` writes, so on a new home a signature, also
one that another machine requests through the forwarded agent, would end with `No secret key`. The
service `gpg_card_learning` of every login, the program `card_learning.sh`, therefore reads every
two seconds the interfaces of USB of the class of smart cards, `0b`, from `/sys/bus/usb/devices`,
and runs `gpg --card-status` once whenever that set changes and is not empty, until it succeeds, so
every card plugged in teaches the agent its keys, and the card is never addressed while nothing
changes.

For every trusted key of the node, the activation of the home imports the public key from its
file, then gives every such key ultimate trust and checks the trust database with `--yes`, so a
signature by that key never warns that the key is not certified; `--yes` makes the check run every
time, quietly, where in batch mode without it gpg reports that no check is needed. Every such step runs with `--no-autostart`, since a public key needs no
agent: an agent the activation started would own the socket, and the agent of the session would
end at once and be restarted again and again. Its interface offers `gpg2` of its package as
the program that signs.

## Forwarded agents

A machine without a card signs with the cards of the machines that reach it over SSH. Its setting
`forwarded_agents` names those machines, none by default, such as `amaru` and `nani`. Each forwards
the extra socket of its agent onto the socket of the home `/run/user/<id>/gnupg-remote/<name>` of
this machine, in the memory of the session and never in the home of the person, whose directory
below `/run/user/<id>/gnupg` gpg derives from that home, such as `d.dcyad1wyet3j44c7fqf4hh8e` for
`amaru` and `d.sai3hood9xh4bgdjqeokde4s` for `nani` of the person with the id 1000. The service `gpg_forwarded_directories` of every login,
the program `forwarded_directories.sh`, creates each home and its directory of sockets, since sshd
binds a forwarded socket only into a directory that exists. The program that signs is then
`gpg-signature`, the script `forwarded_signature.sh`: every call of gpg but a signature goes to the
gpg of the machine and its own keys; a signature asks every forwarded agent that answers at once,
after it imported every trusted key into its home, and the card touched first signs, while the
agent of every other machine closes its prompt as its client goes away. Without an answering
agent, it reports that no card is reachable.
