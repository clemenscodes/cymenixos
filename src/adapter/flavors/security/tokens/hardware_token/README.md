# Hardware token

The port `flavors.(flavor).security.tokens.hardware_token`, an `Option`: the kinds of hardware
token the accounts of the machine use, a list of adapters its node selects, side by side, such as
the YubiKeys beside the tokens of another maker, each with its tools, the access of the account at a
seat to it, and what the flavor does when one arrives or leaves. The port depends on no other port
and states no settings: what an adapter shows on the desktop is a matter of that adapter.

The interface of every adapter states its `pkcs11_module`, the path of the library of PKCS#11
through which a program reaches the keys of its tokens, or none where its tokens offer none, so a
program that loads such a module, such as p11-kit, knows no adapter.

It also states its `decryption_program`, or none where its tokens decrypt nothing: the program that
opens a file of age sealed for its tokens, `<program> [--start] <file>... --output <path>...`, in
one attempt, writing the plaintext of every file to its path and ending with an error where none of
its tokens answers. `--start` says that the machine is starting and no agent of an account runs, so
the adapter reaches its tokens at the seat and asks their PIN on the console. Everything a token
needs to decrypt, its library, its daemon and its prompt, is the knowledge of its adapter alone, so
a program that decrypts with the tokens of the flavor, such as an adapter of the secrets, reads this
port and knows no adapter.

Its `signature` states the programs that sign with the keys of its tokens, each none where its
tokens sign nothing. `image_program`, `<program> --key <uri> [--certificate <file>]... [--] <file>...`,
signs, with a token of one of the certificates or with any where none is named, every program
of EFI among its arguments in location with Authenticode, with the key of the token at the URI of
PKCS#11 and the certificate the token retains beside that key, so each token signs with its own key
of the database of the firmware, and ends with an error where none of its tokens signed. A token
reads that certificate itself, since every card of the owner retains a certificate of its own.
`file_program`, `<program> [--signer <fingerprint>] [--public-key <file>]... [--exclusion <name>]...
[--] <directory>...`, writes a detached OpenPGP signature `<file>.sig` beside every file below the
directories whose signature is missing or older than the file, removes every signature whose file
is gone, ends without a prompt where nothing is pending, and ends with an error where none of its
tokens signed. How a token is reached, where its PIN comes from and which tokens race is the
knowledge of its adapter alone, so the signature of the start reads this port and knows no
adapter.

Its adapter reads two kinds of values from the channel `tokens` of the interface `linux`, so a
program that works with a token never watches the devices itself and never knows an adapter of a
token. `arrival.programs` are the programs that
run as the account at a seat whenever a token arrives, each without an argument and ending with
success once it knows the token, such as an agent of keys that learns the keys of a card; an
adapter runs every program of an account only for that account, and again on the next arrival.
`passphrase.prompts` are the pinentries through which the PIN of a token is asked where no account
is at the terminal, such as the pinentry of an agent of keys that asks the account at whatever
machine the account works; an adapter that asks for a PIN hands the first of them its requests and
asks with its own prompt where it receives none.
