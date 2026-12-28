# Agent

The port `flavors.(flavor).applications.keys.agent`, an `Option` and a role of an account: the agents
that retain the private keys of an account, request the passphrase of a key where they need one, and
sign and decrypt with them, a list of adapters side by side, such as an agent of OpenPGP beside an
agent of SSH: its node selects them by their names in `adapter`, such as `adapter = [ "gnupg" ];`,
and retains the settings of each under `adapters.<name>`. The node of a flavor is the agents of
every user, and `preferences.(user).applications.keys.agent` states the agents of one user. Its
setting `trusted_keys` states every public key the account trusts, by the file that contains it and
by its fingerprint, so a signature by such a key never warns that the key is not certified.

Its setting `default_agent` names one of the adapters it selects, or none: the agent whose programs
another role signs and encrypts with. Every adapter states in the field `default_selection` of its interface
whether it is that one, and where the node selects one adapter alone and names none, that adapter
is the default.

The port depends on the smart card of the flavor, `flavors.(flavor).security.tokens.smart_card`,
where the flavor has one, so an agent that reads a card shares it with the service of the smart
cards. Its setting `smart_card` declines that service for the agents where it is `null`, so an agent
reaches the card on its own, and `{ }`, the default, follows the flavor. Its
setting `forwardings` names the `origins`, the machines whose agent reaches this one over a remote
shell, none by default.

The port depends on no desktop, since
the keyring depends on the agent and an editor on the keyring, and the desktop depends on the
editors through the mail clients and the viewer of documents, so a dependency on the desktop
would be a cycle.

The interface of an agent offers its `programs`, or none where it offers no program to other
roles: the `signature`, the program that signs, which another role, such as the client of a version
control system, reads to sign with the keys of the account, and the `encryption`, the program that
encrypts, decrypts and imports keys, which a mail client reads to decrypt a message and to import
the key of a message. Its `sockets`, or none where the agent reaches no host through them, state the
`local_path` socket of the agent and the `forwarding_directory` where the agents of the origins arrive,
both relative to the runtime directory of the account, which a remote shell reads to forward the
agent.
