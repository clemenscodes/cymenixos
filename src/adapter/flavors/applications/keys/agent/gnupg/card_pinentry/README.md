# Card pinentry

The pinentry of a card that an account may plug into any machine: a program that speaks the protocol
of pinentry, Assuan, and answers `GETPIN` with the PIN that the first agent of GnuPG gives, which
it asks all at once with `GET_PASSPHRASE`: the agent of the account on this machine and every agent
forwarded below `/run/user/<id>/gnupg-remote/<machine>`, the account by the variable every elevation of the flavor offers as its `identifier_variable` in
the channel `elevation` of the interface `linux`, such as `SUDO_UID`, under that elevation and by
the account that runs the program otherwise. Each agent shows its own pinentry on the screen of its
machine, so the request reaches the owner at whatever machine the account works, and the requests
that did not answer end. `SETDESC` becomes the description and `SETPROMPT` the prompt of every request, and every other
command is accepted. A program that asks a pinentry for the PIN of a card, such as `rage` with the plugin of
the YubiKey through `PINENTRY_PROGRAM`, or the signature of the boot, uses it, so no PIN of a card
is ever read from a terminal. It belongs to the adapter `gnupg`, since only that adapter knows the
agent and its sockets: the adapter hands it to the command `cymenixos` of its machine as
`PINENTRY_PROGRAM` and to the hardware tokens as their prompt of a passphrase.

The PIN of a card, a request whose description contains the serial scdaemon writes as `12 345 678`,
stays at the machine of the agent, since a card is asked only where it is plugged in. And a window whose
text a file below `/run/user/<id>/card-windows` contains belongs to another machine: `yubikey_image_signature`
opened it there, and an older card pinentry handed it on, so the program refuses it.

Where `CARD_LOCAL_PINENTRY` names a pinentry, the program is the pinentry of the agent of GnuPG
itself, as the adapter `gnupg` and the old tree of amaru set it: it asks that pinentry on this
machine directly, with the `OPTION`, `SETDESC` and `SETPROMPT` the agent sent, instead of the
agent of this machine, which waits for this very pinentry, and the forwarded agents beside it, so
every request of a passphrase reaches the owner at whatever machine the account works. It asks every forwarded agent with the cache
`cymenixos-card-race`, which that agent hands its pinentry as `SETKEYINFO u/cymenixos-card-race`,
and clears that cache first, so a pinentry that receives it asks its own machine alone and a
request never travels on from machine to machine. A request whose client sets `PINENTRY_USER_DATA`
to `cymenixos-card-race`, which the agent hands its pinentry, asks its own machine alone as well:
`gpg-signature` sets it for every window it opens, since it decides itself which machine asks.

Where `CARD_AGENT_SOCKET` names a socket, it asks that agent beside the others, once, so a request
for the PIN of the card of the location of a deployment, such as the system in memory of a machine that
reaches the agent of the account through that socket, appears on the screen where the account
works.

`GETINFO pid` it answers with its own process, since the agent hands that number to its client as
`PINENTRY_LAUNCHED`, and a proxy of the agent, such as the detector of the touch of a YubiKey,
waits for the end of that process: without the answer the agent reports a number that names no
pinentry, and the proxy waits for it forever, retains a descriptor for every prompt until it reaches
its limit, and then drops every connection, the one of a prompt that is still open included.

A confirmation counts as given where its reply contains no error but `Unknown option`, which a
pinentry such as `pinentry-gnome3` sends for an `OPTION` of the agent it does not know, so the
confirmation of an inserted card goes on to its PIN. A report of a request without an answer leaves out that
error, too. An agent opens one window and lets a second request wait for a minute, after which it answers
`67108926`. That answer and `83886142`, the window whose time ran out, repeat the request.

A window that tells the owner what a card wants, `MESSAGE`, and a confirmation, `CONFIRM`, reach
every agent as `GET_CONFIRMATION` with the description, so the window of a touch opens at every
machine as a request for a PIN does, and it ends as that request ends: once its caller ends or
stops it, and the window of every machine closes; an agent that answers at once, or the owner who
closes the window at one machine, closes no other window. As the pinentry of an agent, where
`CARD_LOCAL_PINENTRY` names a pinentry, it hands a window or a confirmation to the forwarded agents
as well, so the confirmation of a commit reaches the owner at whatever machine the account works.
Every request it hands on sets `PINENTRY_USER_DATA` to `cymenixos-card-race` through `OPTION
putenv`, since no cache marks a confirmation, so the pinentry that receives it asks its own machine
alone and no request travels on from machine to machine.
`SETERROR` becomes the error of the next request for a PIN, the error of `GET_PASSPHRASE` of every
agent and `SETERROR` of the pinentry of this machine, so a prompt after a wrong PIN says so, and the
request after it starts without that error.

Where the account has a display at this machine, a socket `/run/user/<id>/wayland-<number>`, a
window or a confirmation also opens there through the pinentry the adapter declares for its agent,
as that account, and the agent of this machine is not asked for it, so the window appears at this
machine even where its agent still runs an older `card-pinentry` that confirms at once.

A request that did not answer ends by the end of its own `gpg-connect-agent`, never of a shell
around it: the agent of GnuPG watches the connection of its client while its pinentry waits for
`GETPIN`, and sends the pinentry `SIGINT` once that connection reaches its end, as
`agent/call-pinentry.c` of GnuPG 2.4.9 does in `watch_sock`, also through a socket that SSH
forwards, whose end SSH passes on to the agent of the other machine. `pinentry-gnome3` ends on
`SIGINT`, and the prompter of gcr closes its window once its caller vanishes from the bus. So every
request runs `gpg-connect-agent` itself in the background and is stopped by its own identifier.
The program stops every request it started once one answers, once it receives `SIGTERM`, `SIGINT`
or `SIGHUP`, and once its caller ends, which it checks every second, so a race whose client lost or
gave up closes the pinentry of every machine. A request that already ended, as every request of a race after its
winner, it stops in silence; only a request that still runs and refuses its stop it names on
standard error.

Every request that ends without a PIN, and every agent socket that is
absent, it names on standard error with the reply of the agent, such as `ERR 67108949 No
pinentry`, so a prompt that never appeared leaves its cause in the log of the request.
