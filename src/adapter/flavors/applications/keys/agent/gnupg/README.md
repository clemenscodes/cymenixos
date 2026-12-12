# GnuPG

The adapter `gnupg` of the port `flavors.(flavor).applications.keys.agent`: GnuPG among the
programs of the user, its agent as a service of the user, and its
directory `.gnupg`, which the user alone reads and the machine keeps across starts.
`.gnupg/gpg-agent.conf`, from `foreign_code/gpg-agent.conf`, names `agent-pinentry`, which runs
the `card-pinentry` of the platform with `CARD_LOCAL_PINENTRY` set to the program of the setting
`passphrase.prompt`, or else the `passphrase_prompt` of the authentication agent of the flavor,
or else `pinentry-curses`: every request of a PIN or a passphrase shows
that prompt on this machine and, at the same time, on every machine whose agent is forwarded here,
and the first answer wins, so the PIN of a card that a commit signs with reaches the person at any
machine. And
`.gnupg/scdaemon.conf` states the options of the setting `smart_card.options`. Where the setting
states none, it follows the smart card of the flavor: a smart card whose `access` is
`shared_daemon` gives `disable-ccid` and `pcsc-shared`, so the daemon of the smart cards reaches a
card through that daemon and shares it with other programs, and a flavor without a smart card, or
a node whose `smart_card.presence` is `absence`, gives no option, so the daemon reaches the card on
its own. Every interactive zsh of the user runs `foreign_code/initialization.zsh`,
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
`updatestartuptty`, without a terminal, so the prompt of such a request appears in the session. A
service of the user receives no display, so it finds the display itself, whatever its protocol:
the socket `wayland-<n>` below `$XDG_RUNTIME_DIR` as `WAYLAND_DISPLAY`, or else the socket `X<n>`
below `/tmp/.X11-unix` as `DISPLAY`. It reads no desktop, since a dependency of the agent on the
desktop would be a cycle, and it watches every two seconds the process of the agent
and that socket, handing the session over again whenever the agent restarts or the session
starts anew, so a prompt of the card reaches the screen of every machine where the person signs.

The agent signs with a key of a card only once it knows the stub of that key in
`.gnupg/private-keys-v1.d`, which `gpg --card-status` writes, so on a new home a signature, also
one that another machine requests through the forwarded agent, would end with `No secret key`. The
service `gpg_card_learning` of every login, the program `card_learning.sh`, therefore reads every
two seconds the interfaces of USB of the class of smart cards, `0b`, from `/sys/bus/usb/devices`,
and runs `gpg --no-autostart --card-status` whenever that set changes and is not empty, until it
succeeds or five times, so every card plugged in teaches the agent its keys, a card without a
key of OpenPGP, such as one of PIV alone, is not asked every two seconds without end, no agent
starts before the one of the login, and the card is never addressed while nothing changes.

For every trusted key of the node, the activation of the home imports the public key from its
file, then gives every such key ultimate trust and checks the trust database with `--yes`, so a
signature by that key never warns that the key is not certified; `--yes` makes the check run every
time, quietly, where in batch mode without it gpg reports that no check is needed. Every such step runs with `--no-autostart`, since a public key needs no
agent: an agent the activation started would own the socket, and the agent of the session would
end at once and be restarted again and again. Its interface offers `gpg2` of its package as
the program that signs.

## Forwarded agents

Every machine of a person signs with every card, whichever machine it is plugged into: each
machine forwards the extra socket of its agent to every other machine it reaches over SSH, and
signs with its own agent and with every agent forwarded to it. The machines that forward to
this one are the `origins` of the setting `forwardings` of the port, such as `amaru`, `nani` and
`oro`, so a machine joins every race of the cards once the person names it as an origin. The
interface offers the `programs`, `gpg2` or `gpg-signature` as the `signature` and `gpg` as the
`encryption`, and the `sockets`, `gnupg/S.gpg-agent` as the `local` socket and `gnupg-remote` as
the `forwarding_directory`, so a remote shell forwards the agent without naming a path of its own.
Each forwards onto the plain path `/run/user/<id>/gnupg-remote/<name>/S.gpg-agent` of this
machine, in the memory of the session and never in the home of the person, a path no hash names,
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
closes its prompt as its client goes away. Where no agent signs, it reports the error of the last.
