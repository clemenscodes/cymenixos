# Agent

The port `flavors.(flavor).applications.keys.agent`, an `Option` and a role of a person: the agent
that keeps the private keys of a person, requests the passphrase of a key where it needs one, and
signs and decrypts with them. The node of a flavor is the agent of every user, and
`preferences.(user).applications.keys.agent` states the agent of one user. Its setting
`trusted_keys` states every public key the person trusts, by the file that contains it and by its
fingerprint, so a signature by such a key never warns that the key is not certified.

The port depends on the smart card of the flavor, `flavors.(flavor).security.tokens.smart_card`,
where the flavor has one, so an agent that reads a card shares it with the service of the smart
cards. Its setting `smart_card` declines that service for the agent with the `presence` `absence`,
so the agent reaches the card on its own, and the `presence` of none follows the flavor. Its
setting `forwardings` names the `origins`, the machines whose agent reaches this one over a remote
shell, none by default.

The port also depends on the authentication agent of the flavor,
`flavors.(flavor).session.desktop.authentication`, where the flavor has one, so an agent requests
a passphrase through the prompt the authentication agent offers. It depends on no desktop, since
the keyring depends on the agent and an editor on the keyring, and the desktop depends on the
editors through the mail clients and the viewer of documents, so a dependency on the desktop
would be a cycle.

Its interface offers its `programs`: the `signature`, the program that signs, which another role,
such as the client of a version control system, reads to sign with the keys of the person, and
the `encryption`, the program that encrypts, decrypts and imports keys, which a mail client reads
to decrypt a message and to import the key of a message. Its `sockets` state the `local` socket
of the agent and the `forwarding_directory` where the agents of the origins arrive, both relative
to the runtime directory of the account, which a remote shell reads to forward the agent.
