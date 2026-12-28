# GnuPG

The adapter `gnupg` of the port `flavors.(flavor).applications.keys.agent`: GnuPG among the
programs of the user, its agent as a service of the user, and its
directory `.gnupg`, which the user alone reads and the machine retains across starts.
`.gnupg/gpg-agent.conf`, from `foreign_code/gpg-agent.conf`, names `agent-pinentry`, which runs
its `card_pinentry` with `CARD_LOCAL_PINENTRY` set to the program of the setting
`passphrase.prompt`, or else `pinentry-curses`: every request of a PIN or a passphrase shows
that prompt on this machine and, at the same time, on every machine whose agent is forwarded here,
and the first answer wins, so the PIN of a card that a commit signs with reaches the owner at any
machine. And
`.gnupg/scdaemon.conf` states the options of the setting `smart_card.options`. Where the setting
states none, it follows the smart card of the flavor: a smart card whose `access` is
`shared_daemon` gives `disable-ccid`, so the daemon of the smart cards reaches a card through that
daemon and retains it for itself, since under `pcsc-shared` scdaemon never retains the verified PIN of
a YubiKey and every signature asks for it again. A program that reaches the card past gpg first
sends `SCD KILLSCD` to the agent of the account, so that agent lets the card go, and
the next signature asks for the PIN once more; and a flavor without a smart card, or
a node whose `smart_card` is `null`, gives no option, so the daemon reaches the card on
its own. Every interactive zsh of the user runs `foreign_code/initialization.zsh`, which sets
`GPG_TTY` to its terminal. It also asks every shell of the machine of its flavor for the terminal
variable `GPG_TTY`, as `terminal_variables` in the channel `shells`, which reaches nothing where
the flavor has no such shell, so every interactive shell sets it to its terminal, where the prompt
requests the passphrase.

`card_pinentry` is the pinentry of every request of a PIN on the machine: the adapter hands it to
the command `cymenixos` of its machine as `PINENTRY_PROGRAM`, through `command.variables` in the
channel `root`, which reaches nothing where no reader of that channel is selected, so every request
of the command for a passphrase or the PIN of a card reaches the agent of the account, and it hands
it to the hardware tokens of its flavor, in the channel `tokens`, as their prompt of a passphrase, so a token that decrypts
while the machine starts asks the account the same way. The platform knows no agent of keys.

A program of the user such as `gpg` starts an agent of its own where none responds, as while the
service restarts, and that agent would retain the socket, so the service would end at every start
with `a gpg-agent is already running`. The service therefore first ends every agent that responds
with `gpgconf --kill gpg-agent` and waits until none responds, so the agent of the service is the
only one. `gpg-agent --daemon` always forks, and its first process ends at once, so a supervisor would start
it again and again while the agent of the first start retains the socket. The service therefore runs
`gpg-agent` with a program, `gpg-agent-anchor`, which waits: its first process becomes that program,
which the supervisor retains, and the agent runs as its child, so exactly one agent runs, the one of
the service. The agent would notice the end of that program only within four seconds, so the
program ends the agent itself with `gpgconf --kill gpg-agent` and its own `sleep` once the
supervisor stops it, so a session that ends leaves no process of the agent behind. The agent ignores what happens to
its socket, so it goes on running where another program, such as the detector of the touch of a
YubiKey, moves the socket aside and listens instead of it.

The agent starts with the first login, before any graphical session, so a prompt that
`pinentry-gnome3` draws in the session would find neither its display nor its bus, and a request
without a terminal of its own, such as a signature through an agent forwarded to another machine,
would end with an error. Once the graphical session of the user runs, the service
`gpg_agent_session` therefore hands the agent the environment of that session through
`updatestartuptty`, without a terminal, so the prompt of such a request appears in the session. A
service of the graphical session receives the environment of that session from the port
`flavors.(flavor).session.account_services`, so it reads the display from it, `WAYLAND_DISPLAY`, or
else `DISPLAY`, and never guesses a socket. It reads no desktop, since a dependency of the agent on
the desktop would be a cycle through the clients of the mail that sign with the agent. It watches
every two seconds the process of the agent and hands the session over again whenever the agent
restarts, and a new session starts the service anew with its own environment, so a prompt of the card reaches the screen of every machine where the owner signs.

The agent signs with a key of a card only once it knows the stub of that key in
`.gnupg/private-keys-v1.d`, which `gpg --card-status` writes, so on a new home a signature, also
one that another machine requests through the forwarded agent, would end with `No secret key`. The
adapter therefore hands the hardware tokens of its flavor the program `gpg-card-learning`,
`card_learning.sh`, as one of their `arrival.programs`: the adapter of the token runs it as the user
whenever a token arrives, and it runs `gpg --no-autostart --card-status`, so every card plugged in
teaches the agent its keys and no agent starts before the one of the login. How a token arrives is
the knowledge of the adapter of the token alone.

For every trusted key of the node, the activation of the home imports the public key from its
file, then gives every such key ultimate trust and checks the trust database with `--yes`, so a
signature by that key never warns that the key is not certified; `--yes` makes the check run every
time, quietly, where in batch mode without it gpg reports that no check is needed. Every such invocation runs, in that order, with `--no-autostart`, since a public key needs no
agent: an agent the activation started would own the socket, and the agent of the session would
end at once and be restarted again and again. Its interface offers `gpg2` of its package as
the program that signs.

## Forwarded agents

Every machine of an account signs with every card, whichever machine it is plugged into: each
machine forwards the extra socket of its agent to every other machine it reaches over SSH, and
signs with its own agent and with every agent forwarded to it. The machines that forward to
this one are the `origins` of the setting `forwardings` of the port, such as `amaru`, `nani` and
`oro`, so a machine joins every race of the cards once the account names it as an origin. The
interface offers the `programs`, `gpg2` or `gpg-signature` as the `signature` and `gpg` as the
`encryption`, and the `sockets`, `gnupg/S.gpg-agent` as the `local_path` socket and `gnupg-remote` as
the `forwarding_directory`, so a remote shell forwards the agent without naming a path of its own.
Each forwards onto the plain path `/run/user/<id>/gnupg-remote/<name>/S.gpg-agent` of this
machine, in the memory of the session and never in the home of the account, a path no hash names,
so every declaration of a forwarding names it alike. The service `gpg_forwarded_directories` of
every login, the program `forwarded_directories.sh`, creates each home
`/run/user/<id>/gnupg-remote/<name>`, since sshd binds a forwarded socket only into a directory that
exists, and links the socket gpg derives from that home below `/run/user/<id>/gnupg` to the plain
path, so gpg finds the forwarded agent where it looks. Each machine binds only the socket of its
own name, so the session of one machine never replaces or removes the socket of another.

The program that signs is then `gpg-signature`, the script `forwarded_signature.sh`: every call of
gpg but a signature goes to the gpg of the machine and its own keys; a signature asks the agent of
the machine and every forwarded agent that answers at once, after it imported every trusted key
into the home of each, and the card touched first signs, while the agent of every other machine
closes its prompt as its client goes away. Every signature of that race sets `PINENTRY_USER_DATA`
to `cymenixos-card-race`, so the card pinentry of each agent asks its own machine alone: each
machine shows one window, for the card plugged into it, or asks for a card where none is. A card never asks
again after a wrong PIN: gpg ends with `FAILURE sign` and the code 87 of a bad PIN on the descriptor of
the status that git hands it, so the program starts that signature anew and its machine asks once more. While
the race waits, it looks every two seconds for an agent that answers and has no signature of the
race yet, such as that of a machine that woke after the race started, and starts one there too.
Where no agent signs, it reports the error of the last.

It supports the interface `linux` of the system and offers its realization in the channels `home`,
`shell`, `root`, `shells` and `tokens` of that interface, and reads the channel `elevation`, whose
`identifier_variable` of every elevation its card pinentry reads before the account that runs it.

For the check of a machine, its home offers in its `probes` the probe `key_agent`, which passes
while gpg-agent runs for the account.
